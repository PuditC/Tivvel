# Tivvel character studies

The three front views in `compare.png` share a baseline and a visible height of 326 px, measured from the lowest foot to the highest part of the silhouette. Each option sheet includes the neutral pet on light and dark backgrounds in native 48 × 48 px tiles. The third tile shows the error expression. The last pose in the strip shows sleep. Error and sleep share a stopped posture, with different eyes and mouths.

## A · Tivvel

**Personality.** A patient cable keeper who always leaves the loose end where you can reach it.

A reel belongs among the cables on a developer’s desk. The mint flanges bracket Tivvel’s face even at icon size. The loose plug gives the pet a way to ask for a hand that makes sense before you learn the state labels.

| State | What the developer sees |
| --- | --- |
| Idle | The reel sits level. The plug hangs in a short hook above the left rim and both mitts rest low. A slow breath barely shifts the hook. |
| Thinking | The barrel tips toward one shoulder. A mitt touches the cheek, one eye narrows and the cable curls inward. Hold the pose between blinks. |
| Working | The plug comes around the left rim into the foreground. One mitt feeds the cable across the body while the other reaches to take it. The feet alternate in a short tread. |
| **Asking** | Both mitts rise clear of the flanges. The cable straightens to its full height and presents its coral plug above the crown. Tivvel looks straight out with a round, open mouth. Hold the plug high while input is pending. |
| Done | The reel rocks onto one foot. The higher mitt gives one wave and both eyes turn into smiling arcs. The plug settles into a loose hook. |
| Error / sleep | The barrel lists and the loose plug drops beside the flange. A caught cable gives Tivvel one pinched eye and a crooked frown on error. Closed lids and a soft mouth settle into sleep. |

**Palette.** Reel teal `#248982` · flange mint `#87D1B8` · cord petrol `#28575B` · ferrule coral `#FF815F` · face ink `#192F34` · contact ivory `#F7E9CE`.

### Build notes

- Center the axle at `(0, 1.00, 0)`. Rotate a cylinder onto X. Give the barrel a radius of 0.64 and a length of 1.78. Put three round windings around each end using tori with a tube radius of 0.052. Leave the central 0.9 units smooth for the eyes and mouth.
- Spin a beveled annular flange at each end, centered at X ±0.915. Its outer radius is 0.79 and its hub opening has radius 0.28. Recess the teal barrel end behind the mint rim to create the dark, concentric socket visible in the three-quarter view.
- Build the loose cable from a short chain of overlapping capsules along a cubic Bézier. A coral cylinder with rounded shoulders and one ivory contact caps the final tangent. Animate four curve controls. The root stays behind the viewer-left rim as the tip moves between the crown and the mitt.
- Set the ink eyes on the curved barrel at X ±0.23 and Y 1.11. Use shallow ellipsoids for eyes and mitts, a curved tube for the mouth, and two petrol oval shoes. Turn the face toward the camera for asking.

| Outfit anchor | Neutral origin (X, Y, Z) | Mount and clearance |
| --- | --- | --- |
| `head` | (0.00, 1.64, 0.00) | Top center of the barrel, between the flanges. A narrow hat base fits the smooth center. Raise a wider brim above the windings. |
| `neck` | (0.00, 0.71, 0.57) | Lower front barrel, below the smile. Curve the scarf around the barrel and let its ends fall forward. |
| `back` | (0.00, 1.00, −0.64) | Rear center of the barrel. Keep cape ties toward the center so the free cable can swing on the left. |
| `leftHand` | (−1.04, 0.57, 0.53) | Front surface of the left mint mitt. Its distal arm pivot follows cable feeding. |
| `rightHand` | (+1.04, 0.57, 0.53) | Front surface of the right mint mitt. A lantern handle can swing below the palm. |

## B · Pletta

**Personality.** A methodical little bellows who draws a breath before speaking.

Pletta turns progress into an amount of visible space. A developer can see the plum folds pumping in peripheral vision. When they open fully and hold, the change from repeated movement to a tall, still pose signals that the session needs an answer.

| State | What the developer sees |
| --- | --- |
| Idle | The three pleats sit evenly spaced under an ochre lid with a slight natural cant. The hands dangle. A shallow breathing cycle preserves the three stripes. |
| Thinking | One side of the lid sinks toward a raised palm. The pleats fan open on the opposite side and one eyebrow lifts. |
| Working | The lid pitches the other way. One palm braces the lower board while the opposite corner pumps. Alternating feet give the compression a steady beat. |
| **Asking** | The lid levels and rises to nearly twice its idle clearance above the lower board. Both hands reach the lid’s upper corners. Three broad plum gaps, wide eyes and an open mouth hold together as one tall signal. |
| Done | The folds close in a single squeeze and Pletta bows, smiling with closed arc eyes and one hand extended. |
| Error / sleep | The lid rests on a diagonal and the folds bunch at one edge. Uneven open eyes and a frown make the jam visible on error. Sleep keeps the low profile and closes both eyes. |

**Palette.** Ochre shell `#E6A749` · plum gusset `#663E58` · mauve fold edge `#AB718C` · honey binding `#F6CC7D` · face ink `#3D2939` · eye glint `#FFF0D9`.

### Build notes

- Stack two rounded-rectangle boards around Y. Make each from a beveled `ExtrudeGeometry` with a rounded rectangular outline, then orient it horizontally. The lower board is about 1.66 wide × 1.04 deep × 0.18 high. The ochre upper shell is 1.85 wide × 1.19 deep × 0.76 high, with a tapered crown. Put the face on its forward wall.
- Connect the boards with three closed gussets. For each, loft a ring of rounded-rectangle points from a narrow valley to a wide ridge and back to a valley. Give the narrow ridge its own mauve material group. At idle the concertina spans Y 0.425 to 1.055. For asking, extend that span from 0.63 to 1.14 units.
- Keep the bottom ring fixed and transform the top ring with the lid. Interpolate ring heights and tilt through the three folds so the gusset meets both boards during compression. Parent the face, arms, side loop and crown to the lid. A short capsule chain bent into a U forms the thumb loop on the right side. Two small studs secure it.
- Use two pill-shaped eyes with separate short eyebrows. Oval binding-colored palms let the dark arms remain visible across the ochre face. Keep hats on the moving lid and leave the front of the concertina exposed.

| Outfit anchor | Neutral origin (X, Y, Z) | Mount and clearance |
| --- | --- | --- |
| `head` | (+0.04, 1.76, 0.00) | Crown of the upper board. Center the hat on the lid so it rises with the face. |
| `neck` | (0.00, 1.08, 0.57) | Front lip of the upper shell. Short scarf tails travel with the lip and clear the first fold. |
| `back` | (+0.02, 1.40, −0.57) | Rear wall of the upper shell. Hang a cape behind the pleats. |
| `leftHand` | (−0.97, 0.91, 0.41) | Front of the lower-left palm in the neutral front view. Parent it to the moving wrist. |
| `rightHand` | (+0.95, 0.81, 0.41) | Front of the right palm below the fixed side loop. The lid’s slight resting tilt accounts for the height difference. |

## C · Vey

**Personality.** A quiet seed courier who banks into a breeze and raises a sail when it needs directions.

Vey takes up little horizontal space at rest. Its one large wing communicates above the face, so a user can see the signal even when the hands are carrying seasonal props. Turning the wing exposes its apricot reverse, giving asking a color change and a new outline in the same gesture.

| State | What the developer sees |
| --- | --- |
| Idle | The fig-colored kernel stands upright. A single windowed sage wing sweeps up from one shoulder, framing air beside the crown. The hands hang loose and the pupils face forward. |
| Thinking | Vey tips the kernel, brings one hand to the cheek and lowers the wing toward horizontal. The eyes glance up toward the wing. |
| Working | The kernel banks forward, the wing streams back and the feet split into a running step. The gaze travels toward the leading hand. |
| **Asking** | The kernel faces front, both palms rise to the cheeks, and the wing pivots upright. It rolls over to show a full apricot paddle above the wide eyes. Keep the upright pose and warm field visible until answered. |
| Done | One hand lifts in a salute, the kernel rocks back and the wing opens sideways in a short sweep. Smiling eye arcs remain visible after the sweep. |
| Error / sleep | The wing folds down the side of the husk and both hands tuck in. Pinched, uneven eyes and a frown mark a stalled flight. Closed ivory lids and a small smile mark sleep. |

**Palette.** Fig kernel `#80557F` · sage wing `#A7BE7E` · apricot reverse `#F2AD79` · rose husk seam `#BA86A1` · plum ink `#3D2D47` · eye ivory `#F8ECD7`. Mix a little kernel or ink into the wing materials for the darker molded veins.

### Build notes

- Start with a sphere scaled into a kernel. Shape its latitude rings into a low belly and an off-center point. At Y 0.91 the cross-section has radii 0.72 × 0.58. Taper it to a crown near `(−0.06, 1.96, 0)`. Draw a slender rose seam down the viewer-right cheek with a tapered capsule chain. Place three small pores on the opposite cheek.
- Attach one wing at the viewer-right shoulder, `(+0.405, 1.35, −0.10)`. Trace a narrow root and broad, rounded outer lobe with a `THREE.Shape`. Add an elongated oval to `shape.holes` about two thirds of the way along the wing. Bevel the extrusion around both the rim and the opening. The tip ends about 1.04 units sideways and 1.34 above the root. Bow the faces slightly, give the reverse an apricot material group, and follow the solid side of the opening with two tapered ribs.
- Use two nested rotation groups at the root. The first sets the wing elevation. The second rolls it about its own long axis. For asking, raise the wing roughly 30° from neutral and roll it about 160° to present the apricot reverse. For sleep, fold the wing down alongside the seed and pitch it toward the back.
- Use ivory oval eyes with separate dark pupils, a small ivory mouth, rose palms and dark oval feet. Keep the limbs low on the husk. For the working bank, move the leading foot under the chest and kick the trailing heel back.

| Outfit anchor | Neutral origin (X, Y, Z) | Mount and clearance |
| --- | --- | --- |
| `head` | (−0.09, 1.91, 0.07) | Front edge of the kernel crown. Seat small hats over the crown. Give a wide brim relief on the viewer-right edge, where the shoulder wing passes during asking. |
| `neck` | (0.00, 0.72, 0.55) | Front of the belly immediately below the mouth. A shallow collar follows the widening husk. |
| `back` | (−0.07, 1.00, −0.58) | Rear center of the husk, below the shoulder hinge. End cape fasteners near the center and keep the right edge short enough for the folded wing. |
| `leftHand` | (−0.74, 0.61, 0.38) | Front face of the left rose palm. A small held prop follows the hand to the cheek. |
| `rightHand` | (+0.74, 0.61, 0.38) | Front face of the right rose palm. For tall props, hang the object below the grip so the wing remains visible. |

## Shared rig and wardrobe

Use the outfit API’s front-view convention. +Y is up, +Z faces the viewer, `leftHand` is on −X and `rightHand` is on +X. The tables give **neutral rig-space positions** in the concept model’s units. Convert each point to its parent’s local space once when constructing the rig. Parent hand anchors to the distal arm joint so a held object follows both translation and rotation. The back mount retains the same forward axis, so a cape extends toward −Z.

The host calls its asking state `input`. Bind that state to the large held asking pose. Reserve it for pending input. A small first lift can draw the eye, then the stationary silhouette carries the message with reduced motion enabled. Keep a fixed orthographic framing across states with room above the neutral pet for Tivvel’s plug, Pletta’s extended pleats or Vey’s upright wing.

Use shared primitive geometries and a small set of `MeshStandardMaterial` instances. A starting roughness of 0.5–0.6 on the molded vinyl and about 0.25 on the eyes gives broad body highlights and crisp eye glints. A broad upper-left key, soft front fill and pale rear rim keep the dark shoes and shell edges legible on charcoal desktops.

| Outfit | Suggested attachment |
| --- | --- |
| Christmas | Seat a knit cap on `head` and wrap a short scarf from `neck`. |
| Halloween | Set a pointed hat on `head` and hang a short cape from `back`. |
| Loy Krathong | Cradle a small lotus-shaped krathong at one palm. A second grip can be posed beside its base. |
| Chinese New Year | Fit a festive collar at `neck` and suspend a red lantern below one hand. |
| Morning | Rest a small mug in one palm, with its handle centered on the hand anchor. |
| Night | Seat a soft nightcap on `head` and hang its tassel away from the cable, folds or wing. |

Scale each outfit to the chosen model’s crown width, collar depth and palm spacing. Existing outfit geometry uses the earlier body’s dimensions, so refit the brim, collar and held-object offsets when adopting a direction.
