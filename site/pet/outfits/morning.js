export default {
  id: 'morning',
  build({ THREE, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const { torso } = anchors;
    const oatmeal = matPhysical({ color: 0xd9af7e, roughness: 0.91, sheen: 0.25 });
    const knit = matPhysical({ color: 0xffe7c2, roughness: 0.92 });
    const button = matPhysical({ color: 0x59362b });
    const neckline = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a));
    const hem = a => 1.18 + 0.13 * (1 - Math.cos(a));
    mesh(torso, panel(-Math.PI, Math.PI, hem, neckline, 0.32), oatmeal);
    stroke(torso, ring(a => neckline(a) - 0.03, 0.34), 0.25, knit, true);
    stroke(torso, ring(a => hem(a) + 0.04, 0.34), 0.14, knit, true);
    mesh(torso, panel(-0.13, 0.13, hem, neckline, 0.37, 8, 12), knit);

    // Batch the crossing knit stitches into a single instanced mesh.
    const cables = new THREE.InstancedMesh(new THREE.SphereGeometry(1, 10, 6), knit, 16 * 6);
    const stitch = new THREE.Object3D();
    const up = new THREE.Vector3(0, 1, 0);
    let index = 0;
    for (let column = 0; column < 16; column++) {
      const a = (column + 0.5) * 2 * Math.PI / 16;
      for (let row = 0; row < 3; row++) {
        const y = THREE.MathUtils.lerp(hem(a) + 0.29, neckline(a) - 0.35, row / 2);
        for (const side of [-1, 1]) {
          const lean = side * (row % 2 === 0 ? 1 : -1);
          stitch.position.copy(surfacePoint(a + side * 0.036, y, lean > 0 ? 0.39 : 0.37));
          const tip = surfacePoint(a + side * 0.036 + lean * 0.046, y + 0.18, 0.38);
          stitch.quaternion.setFromUnitVectors(up, tip.sub(stitch.position).normalize());
          stitch.scale.set(0.092, 0.22, 0.084);
          stitch.updateMatrix();
          cables.setMatrixAt(index++, stitch.matrix);
        }
      }
    }
    torso.add(cables);
    for (const y of [1.45, 1.79, 2.14]) {
      oval(torso, button, ...surfacePoint(0.105, y, 0.41), 0.145, 0.145, 0.08);
    }

    const mug = new THREE.Group();
    mug.position.set(-0.83, -0.06, 0.24);
    mug.scale.set(1.36, 1.34, 1.28);
    mug.rotation.y = Math.PI;
    anchors.leftHand.add(mug);
    const ceramic = matPhysical({ color: 0x995630, roughness: 0.57 });
    const glaze = matPhysical({ color: 0xffedcf, roughness: 0.56 });
    const coffee = matPhysical({ color: 0x46271b, roughness: 0.49 });
    const mugProfile = [
      [0, -0.53], [0.43, -0.53], [0.51, -0.46], [0.57, 0.40],
      [0.56, 0.46], [0.49, 0.46], [0.47, 0.39], [0.40, -0.41], [0, -0.41]
    ].map(([x, y]) => new THREE.Vector2(x, y));
    mesh(mug, new THREE.LatheGeometry(mugProfile, 28), ceramic);
    mesh(mug, new THREE.TorusGeometry(0.525, 0.046, 8, 28), glaze, 0, 0.435).rotation.x = Math.PI / 2;
    mesh(mug, new THREE.CylinderGeometry(0.48, 0.47, 0.045, 28), coffee, 0, 0.335);
    mesh(mug, new THREE.TorusGeometry(0.29, 0.083, 8, 20), ceramic, -0.56, -0.01).scale.x = 0.88;

    const steam = matPhysical({ color: 0xfff3df, transparent: true, opacity: 0.47, depthWrite: false });
    const wisps = [-0.33, 0.03].map((x, i) => {
      const points = [[0, 0, 0], [0.13, 0.12, 0], [-0.08, 0.25, 0.018], [0.01, 0.32, 0]]
        .map(p => new THREE.Vector3(...p));
      const wisp = stroke(mug, points, 0.049, steam);
      wisp.position.set(x, 0.58 + i * 0.08, 0);
      return { wisp, x };
    });
    return {
      update(t) {
        wisps.forEach(({ wisp, x }, i) => {
          const phase = t * 2.1 + i * 2.2;
          wisp.position.x = x + 0.082 * Math.sin(phase);
          wisp.position.y = 0.58 + i * 0.08 + 0.055 * Math.sin(phase + 0.8);
          wisp.scale.y = 1 + 0.15 * Math.cos(phase);
          wisp.rotation.z = 0.14 * Math.cos(phase);
        });
      }
    };
  }
};
