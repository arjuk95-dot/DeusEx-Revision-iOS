# Minimal HUD correction (build 2)

Based on `85b4fc4dc901ed25f7a4036d5d909b3b69bc732d` from the existing
`dxe/vsync-off-20261114` build branch. The earlier IPA is traceable to Actions
run `43632003007`; its SHA-256 is
`cf59df6bc3a316264704b8fcc653e7dc8d9d00bc7cef034bc009969ccad8074f`.
That identifies the delivered file, not the app installed on a particular phone.

The earlier code retained an Options overlay and only hid redundant buttons
when it saw exactly ten belt slots. Revision supports both ten- and twelve-slot
belts. It also identifies belt actions by each slot's `objectNum`, and the keyring
by its item, rather than by visual order.

Build 2 removes Options and the launch resolution prompt. The render policy is
always full native resolution with a 60 FPS ceiling; lower network tick limits
still apply. Old render preferences cannot override that policy. The existing
bundle ID, save paths, private profile, and saved control records are retained.
The IPA embeds `DXESourceCommit` and the render policy in its Info.plist.

Controls:

- Tap a hotbar slot to activate its actual belt number. Hold the equipped weapon
  slot for 0.5 seconds to reload with haptic feedback.
- Hold the crouch zone for 0.5 seconds to toggle crouch with haptic feedback.
  Its default anchor follows the actual keyring. Existing custom placements win.
- Tap Objectives for objectives; hold for one second for the main save/load menu.
- Tap Inventory for inventory; hold for one second to edit controls. Drag each
  remaining button or pinch it to resize, then tap the editor-only Done button.
- Next/previous weapon and standalone reload overlays stay removed during
  loading as well as gameplay. Crouch remains visible.

Movement, cancellation, backgrounding, and a completed hold suppress the short
tap. Secondary contacts on hold-owned controls cannot emit duplicate gamepad
actions. Existing direct menu scrolling and larger Persona tabs are retained;
inventory/map dragging and relative gameplay look keep their existing paths.

Validation covers compiled hold/cancellation/repetition, editor drag/pinch,
touch ownership/relative look, glyph geometry, frame ceiling/network limits,
menu swipe classification, and Persona navigation mailbox behavior. CI also
compiles the actual iPhone app and runs packaging rejection/resource checks.

Phone verification remains necessary for haptic feel, crouch/uncrouch across
repeated cycles, ten/twelve-slot hotbars, menu scroll versus inventory/map drag,
tab visibility, full-native scene resolution, and performance under the 60 FPS
ceiling. Install as an update; do not delete the existing app or its saves.
