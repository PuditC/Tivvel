// Test outfit used by tools/gate_outfits.sh. Pure, unlit colours so the gate can count pixels.
export default {
  id: '_test',
  name: 'test',
  build({ THREE, anchors }) {
    // toneMapped: false keeps the colours exact whatever tone mapping the pet uses
    const basic = (c) => new THREE.MeshBasicMaterial({ color: c, toneMapped: false });
    const hat = new THREE.Mesh(new THREE.BoxGeometry(2.2, 2.2, 2.2), basic(0xff00ff));
    hat.position.y = 1.1;
    anchors.head.add(hat);
    const held = new THREE.Mesh(new THREE.BoxGeometry(1.6, 1.6, 1.6), basic(0x00ffff));
    anchors.leftHand.add(held);
    const band = new THREE.Mesh(new THREE.BoxGeometry(9.4, 0.9, 6.0), basic(0x00ff00));
    anchors.neck.add(band);
    // The hat takes a colour per state, so the gate can prove update() got the right state from a screenshot
    // (headless --dump-dom does not reliably run animation frames).
    const STATE_COLOUR = { idle: 0xff00ff, thinking: 0xff0000, working: 0x800000, input: 0x0000ff, done: 0xffff00 };
    return {
      update(t, state) {
        hat.rotation.y = t;
        hat.material.color.setHex(STATE_COLOUR[state] ?? 0xffffff);
        document.body.dataset.testState = state;
      },
    };
  },
};
