# 3D outfit API

An outfit lives in `outfits/<id>.js` and exports a default object with a matching `id` and a synchronous `build(ctx)`. Add meshes or groups to the anchors inside `build` and return an object. Use `{}` for a static outfit or supply `update(t, state)`, `dispose()`, or both. See [christmas.js](./christmas.js) for a full example with curved coat panels, tube trim, a crown mounted on the head, and instanced fur.

```js
export default {
  id: 'example',
  build({ anchors, panel, mesh, matPhysical }) {
    const fabric = matPhysical({ color: 0x477c9a });
    mesh(anchors.torso, panel(-Math.PI, Math.PI, () => 1.24, () => 2.59, 0.12), fabric);
    return {};
  },
};
```

Open `pet/pet.html?outfit=example&state=input&size=40&bg=dark` to preview, or call `await window.pet.setOutfit('example')` in the running page. Use `none` for the base pet or `auto` for the calendar. `now` accepts a local ISO datetime for testing auto mode. The body attributes `data-outfit-requested` and `data-outfit` report the resolved request and active outfit.

`update(t, state)` runs once per animation frame after the pet's pose is applied. `t` is seconds since the current state began, including when swapping outfits mid-state. States are `idle`, `thinking`, `working`, `input`, and `done`. Calling `setState` with the current state preserves its clock. The design sheet calls `input` “asking”. Open `pet/pet.html?state=error&outfit=none` or use `state=sleep` to preview the two stopped poses. Both previews report `idle` to outfits. Animate your own attachments. The host removes the children your build added and releases their attached mesh geometries, materials, and instance buffers. The sphere used by `oval` is shared with the pet. Use `dispose()` for resources you own beyond the attached meshes, such as textures, timers, listeners, or meshes detached during an update. Create fresh outfit resources for each build.

## Anchors and coordinates

Use rig-local units. +Y is up, +Z faces the viewer, and front-view left is −X. The back anchor has the same orientation, so a cape extends toward −Z. Coordinates below are neutral rig-space positions, including the animated hand and shoe mounts.

| Anchor | Neutral origin (X, Y, Z) | Mount and motion |
| --- | --- | --- |
| `torso` | (0, 0, 0) | Floor under the axle. Use for fitted garments. |
| `head` | (0, 6.31, 0) | Top of the smooth drum between the flanges. Hats follow the body tilt. |
| `face` | (0, 4.19, 2.56) | Between the eyes on the front of the drum. |
| `neck` | (0, 2.59, 2.29) | Front collar line below the smile. |
| `back` | (0, 3.75, −2.56) | Rear center of the drum at axle height. |
| `leftArmRoot` / `rightArmRoot` | (∓3.51, 3.19, 1.44), left at −X | Fixed shoulders from which the petrol arms bend. |
| `leftHand` / `rightHand` | (∓4.24, 2.03, 2.43), left at −X | Front of each mint mitt, 0.33 forward of its wrist. Held objects follow the wrist's translation and roll. |
| `feet[0…3]` | (−1.97, 0.53, 0.11), (−1.97, 0.53, 0.91), (+1.97, 0.53, 0.91), (+1.97, 0.53, 0.11) | Left heel, left toe, right toe, right heel. Each pair moves together with its shoe. |

All mounts ride the body. The reel rotates around X during work while the face, clothing and shoulders stay upright on the frame. In thinking, an empty mitt can reach the cheek. In input, both wrists rise to about Y = 5.3 and the cable waves its plug above the left flange. Done rocks onto one foot and lifts the right hand.

## Fit and clearances

- The axle is at (0, 3.75, 0). The central drum is 7.12 long with radius 2.56. The mint flanges extend to X = ±3.88 and Y = 0.59–6.91. The three windings at either end leave the face clear.
- `dims` retains its nominal outfit sizing. `body` reports `{ w: 9, h: 5.4, d: 5.72, r: 1.05 }`. Each arm reports 3.6 × 3.2 × 1.5 and `leg` and `foot` report 2.06 × 1.28 × 1.92. The foot offset is zero on all axes. For the reel's physical contour, use the dimensions above and the fitted surface helpers.
- Eye centers are at X = ±0.94 and Y = 4.19. The smile is centered at Y = 3.47. Reserve the central front from X = −1.65 to +1.65 and Y = 3.05–4.95 for expressions. Include trim and held-object thickness when checking that space.
- Build garments on `torso` with `panel`, `ring` and `surfacePoint`. The envelope hugs the barrel, widens over the windings and flanges, and hangs vertically below the lower curve. Existing hems sit near Y = 1.1–1.3 at the front so that both shoes show.
- Seat hats on the central drum. Allow for the lip of each flange, 0.60 above the crown, and keep the plug's viewer-left sweep clear. Preview the thinking dots and input bubble with the widest hat and tallest hand prop, including at 40 px on light and dark backgrounds.

## Helpers and materials

`ctx` provides `THREE` and the `RoundedBoxGeometry` constructor alongside `anchors`, `dims`, and the helpers below. Vectors are `THREE.Vector3` instances. Surface angles are in radians, with 0 at the front, π at the back, and positive rotation toward +X. Surface coordinates are rig-local, so attach fitted geometry to `torso` or to a group at its origin.

| Signature | Use and example |
| --- | --- |
| `mesh(parent, geometry, material, x = 0, y = 0, z = 0)` | Creates, attaches, and returns a mesh. `mesh(anchors.head, new RoundedBoxGeometry(1, 0.5, 1, 3, 0.15), fabric, 0, 0.25)` |
| `oval(parent, material, x, y, z, sx, sy, sz)` | Returns an attached unit sphere scaled by the given radii. `oval(anchors.head, fabric, 0, 0.85, -0.3, 0.25, 0.25, 0.25)` |
| `panel(start, end, bottom, top, offset = 0, columns = 64, rows = 16)` | Returns fitted buffer geometry. Angles increase from start to end, and bottom/top map angle to Y. `panel(-Math.PI, Math.PI, () => 1.24, a => 2.91 - 0.32 * Math.cos(a), 0.12)` |
| `ring(y, offset, count = 64)` | Returns evenly spaced surface points around the body. Y can be numeric or a function of angle. `ring(a => 2.91 - 0.32 * Math.cos(a), 0.14, 36)` |
| `stroke(parent, points, radius, material, closed = false)` | Returns an attached round tube along the points. `stroke(anchors.torso, ring(1.24, 0.14), 0.08, fabric, true)` |
| `surfacePoint(angle, y, offset = 0)` | Returns a point on the garment envelope at the given angle and Y. Offset moves it horizontally outward along the angle. `button.position.copy(surfacePoint(0, 1.70, 0.18))` |
| `matPhysical(options)` | Creates physical material with roughness 0.62 by default. `matPhysical({ color: 0xffd166, metalness: 0.22, roughness: 0.40 })` |

Pass sRGB hex colors to Three.js. Tivvel uses reel teal `#248982`, flange mint `#87D1B8`, cord petrol `#28575B`, ferrule coral `#FF815F`, face ink `#192F34` and contact ivory `#F7E9CE`. Use rougher lit materials for fabric and small areas of smoother material for hardware. Use `MeshBasicMaterial` for deliberately unlit marks. Reuse geometry and materials within each outfit, and use `THREE.InstancedMesh` for repeated details like the Christmas fur tufts to keep draw calls low.
