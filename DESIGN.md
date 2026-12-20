# Design: Audio hover popout

## Brief

- Job: make the Audio hover popout use the same visual pattern as the existing Bluetooth and Wireless popouts.
- Visitor: someone switching output and microphone during a call, opening the picker from the headphone icon in the dock.
- Next step: hover the headset icon, see the default output and input first, pick one to make it the default.
- Feel: quiet, exact, native to Omacale's existing popouts.
- Must not be: a new panel, new colours/fonts/radii/animations, invented device counts or controls, or click-to-Settings on the icon.
- Real content: `modules/bar/PopoutContent.qml` audio page, `PopoutHeader`, `ConnectionList`, `ConnectionRow`, `ButtonRow`, `IconTextButton`, `AudioService.setAudioSink/Source/Muted`, live PipeWire nodes.

## Chosen reference principle

The user showed the Bluetooth, Wireless and Battery popouts as the target language. Keep that pattern: a header card with a round icon, title and status line; device rows with circular icons and the active/default row marked; pill buttons along the bottom. Apply it to Audio without changing set-default or volume behaviour. Use the principle, not the screenshot's look.

## Direction (preserved, not invented)

- Dials: ENERGY 1 / RHYTHM 1 / MOTION 1. Every size, colour, radius and duration comes from `Tk`, `Colours`, `Anim` and the shared components. No new visual vocabulary.
- Interaction thesis: the audio page is rebuilt from the real Bluetooth/Wireless components. The current default output and input are sorted first and marked active with "Default"; tapping a row calls `AudioService.setAudioSink/Source`. Volume stays on the existing slider, mute becomes a real bottom pill next to Settings, and the header status is derived from the live node counts.
- Allowed patterns: the shared popout header card, joined device rows, circular icons, active-row tint, M3 state layer and pill buttons. No new motion.
