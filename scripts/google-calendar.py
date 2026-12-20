#!/usr/bin/python3
import base64
import hashlib
import http.server
import json
import os
import secrets
import socket
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
import webbrowser
from pathlib import Path


SCOPE = "https://www.googleapis.com/auth/calendar.events.readonly https://www.googleapis.com/auth/calendar.calendarlist.readonly"
TOKEN_URL = "https://oauth2.googleapis.com/token"
EVENTS_URL = "https://www.googleapis.com/calendar/v3/calendars/primary/events"
CALENDAR_LIST_URL = "https://www.googleapis.com/calendar/v3/users/me/calendarList"
DATA_HOME = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local/share")
TOKEN_PATH = Path(DATA_HOME) / "omacale/google-calendar.json"


def save_tokens(tokens):
    TOKEN_PATH.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(TOKEN_PATH.parent, 0o700)
    descriptor, temporary_name = tempfile.mkstemp(prefix=".google-calendar-", dir=TOKEN_PATH.parent)
    with os.fdopen(descriptor, "w", encoding="utf-8") as temporary:
        json.dump(tokens, temporary)
    Path(temporary_name).replace(TOKEN_PATH)
    os.chmod(TOKEN_PATH, 0o600)


def load_tokens():
    try:
        return json.loads(TOKEN_PATH.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def post_form(url, form):
    request = urllib.request.Request(url, data=urllib.parse.urlencode(form).encode(), method="POST")
    request.add_header("Content-Type", "application/x-www-form-urlencoded")
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        try:
            details = json.loads(error.read().decode("utf-8"))
            reason = details.get("error_description") or details.get("error") or str(error)
        except (ValueError, UnicodeDecodeError):
            reason = str(error)
        raise RuntimeError("Google OAuth: " + reason) from error


def authorize(client_id, client_secret):
    verifier = secrets.token_urlsafe(64)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).decode().rstrip("=")
    state = secrets.token_urlsafe(32)
    listener = socket.socket()
    listener.bind(("127.0.0.1", 0))
    listener.listen(1)
    listener.settimeout(300)
    port = listener.getsockname()[1]
    redirect = f"http://127.0.0.1:{port}/"
    params = {
        "client_id": client_id,
        "redirect_uri": redirect,
        "response_type": "code",
        "scope": SCOPE,
        "access_type": "offline",
        "prompt": "consent",
        "state": state,
        "code_challenge": challenge,
        "code_challenge_method": "S256",
    }
    url = "https://accounts.google.com/o/oauth2/v2/auth?" + urllib.parse.urlencode(params)

    class Callback(http.server.BaseHTTPRequestHandler):
        result = None

        def do_GET(self):
            query = urllib.parse.parse_qs(urllib.parse.urlsplit(self.path).query)
            if query.get("state", [""])[0] != state:
                self.send_error(400)
                return
            Callback.result = query.get("code", [None])[0]
            body = b"Google Calendar connected. You can close this tab and return to Omacale."
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *_args):
            pass

    server = http.server.HTTPServer(("127.0.0.1", port), Callback, bind_and_activate=False)
    server.socket = listener
    server.server_address = ("127.0.0.1", port)
    server.server_activate()
    webbrowser.open(url)
    try:
        deadline = time.monotonic() + 300
        while not Callback.result and time.monotonic() < deadline:
            server.timeout = max(0.1, deadline - time.monotonic())
            server.handle_request()
    finally:
        server.server_close()
    if not Callback.result:
        raise RuntimeError("Google authorization timed out.")
    result = post_form(TOKEN_URL, {
        "client_id": client_id,
        "client_secret": client_secret,
        "code": Callback.result,
        "code_verifier": verifier,
        "grant_type": "authorization_code",
        "redirect_uri": redirect,
    })
    refresh_token = result.get("refresh_token")
    if not refresh_token:
        raise RuntimeError("Google tidak mengirim refresh token. Hapus izin Omacale di Google Account lalu coba Connect lagi.")
    save_tokens({"refresh_token": refresh_token, "client_id": client_id, "client_secret": client_secret})
    print(json.dumps({"connected": True}), flush=True)


def access_token(client_id, client_secret):
    tokens = load_tokens()
    if not tokens.get("refresh_token") or tokens.get("client_id") != client_id:
        raise RuntimeError("Connect Google Calendar in Omacale Settings first.")
    result = post_form(TOKEN_URL, {
        "client_id": client_id,
        "client_secret": client_secret,
        "refresh_token": tokens["refresh_token"],
        "grant_type": "refresh_token",
    })
    return result["access_token"]


def get_json(url, token, params):
    request = urllib.request.Request(url + "?" + urllib.parse.urlencode(params))
    request.add_header("Authorization", "Bearer " + token)
    with urllib.request.urlopen(request, timeout=20) as response:
        return json.load(response)


def sync(client_id, client_secret, start, end):
    token = access_token(client_id, client_secret)
    calendars = []
    params = {"minAccessRole": "reader", "maxResults": "250"}
    while True:
        page = get_json(CALENDAR_LIST_URL, token, params)
        calendars.extend(page.get("items", []))
        if not page.get("nextPageToken"):
            break
        params["pageToken"] = page["nextPageToken"]
    events = []
    for calendar in calendars:
        calendar_id = calendar.get("id")
        if not calendar_id or calendar.get("selected") is False:
            continue
        params = {
            "timeMin": start,
            "timeMax": end,
            "singleEvents": "true",
            "orderBy": "startTime",
            "maxResults": "2500",
        }
        calendar_url = "https://www.googleapis.com/calendar/v3/calendars/" + urllib.parse.quote(calendar_id, safe="") + "/events"
        while True:
            page = get_json(calendar_url, token, params)
            for event in page.get("items", []):
                begin = event.get("start", {})
                finish = event.get("end", {})
                events.append({
                    "id": event.get("id", ""),
                    "summary": event.get("summary", "(No title)"),
                    "start": begin.get("dateTime", begin.get("date", "")),
                    "end": finish.get("dateTime", finish.get("date", "")),
                    "allDay": "date" in begin,
                    "location": event.get("location", ""),
                    "calendar": calendar.get("summary", ""),
                })
            if not page.get("nextPageToken"):
                break
            params["pageToken"] = page["nextPageToken"]
    events.sort(key=lambda event: event["start"])
    print(json.dumps({"events": events}, separators=(",", ":")))


def disconnect():
    tokens = load_tokens()
    refresh_token = tokens.get("refresh_token")
    if refresh_token:
        request = urllib.request.Request(
            "https://oauth2.googleapis.com/revoke",
            data=urllib.parse.urlencode({"token": refresh_token}).encode(),
            headers={"Content-Type": "application/x-www-form-urlencoded"},
            method="POST",
        )
        try:
            with urllib.request.urlopen(request, timeout=20):
                pass
        except urllib.error.HTTPError as error:
            if error.code != 400:
                raise
    TOKEN_PATH.unlink(missing_ok=True)


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "status":
        tokens = load_tokens()
        client_id = sys.argv[2] if len(sys.argv) > 2 else ""
        print(json.dumps({"connected": bool(tokens.get("refresh_token")) and tokens.get("client_id") == client_id}))
    elif command == "authorize" and len(sys.argv) == 4:
        authorize(sys.argv[2], sys.argv[3])
    elif command == "sync" and len(sys.argv) == 6:
        sync(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5])
    elif command == "disconnect":
        disconnect()
    else:
        raise RuntimeError("Invalid Google Calendar command.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, urllib.error.URLError, RuntimeError) as error:
        print(json.dumps({"error": str(error)}))
        sys.exit(1)
