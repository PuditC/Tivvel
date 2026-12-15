export default {
  id: 'chinesenewyear',
  build({ THREE, RoundedBoxGeometry, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const red = matPhysical({ color: 0xd92426, roughness: 0.81 });
    const scarlet = matPhysical({ color: 0xf43d30, roughness: 0.74 });
    const darkRed = matPhysical({ color: 0x9e1522, roughness: 0.78 });
    const gold = matPhysical({ color: 0xffc340, roughness: 0.52, metalness: 0.13 });

    const torso = anchors.torso;
    const neckline = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a));
    const hem = a => 1.09 + 0.12 * (1 - Math.cos(a));
    mesh(torso, panel(-Math.PI, Math.PI, hem, neckline, 0.39, 80, 24), red);
    mesh(torso, panel(-Math.PI, Math.PI, a => neckline(a) - 0.30, neckline, 0.43, 64, 3), darkRed);
    stroke(torso, ring(a => neckline(a) - 0.025, 0.45), 0.125, gold, true);
    stroke(torso, ring(a => hem(a) + 0.06, 0.42), 0.083, gold, true);

    const cloud = [[-0.60, -0.05], [-0.52, 0.07], [-0.35, 0.07], [-0.28, 0.22],
      [-0.11, 0.27], [0.05, 0.22], [0.12, 0.11], [0.28, 0.19], [0.45, 0.13],
      [0.49, 0.01], [0.38, -0.09], [0.19, -0.09], [0.11, -0.19],
      [-0.13, -0.19], [-0.27, -0.10], [-0.49, -0.14]];
    for (const angle of [-2.6, -1.55, -0.53, 0.53, 1.55, 2.6]) {
      stroke(torso, cloud.map(([x, y]) => surfacePoint(angle + x * 0.39, 1.89 + y * 1.42, 0.44)),
        0.082, gold, true);
    }
    for (const y of [1.45, 2.10]) {
      const clasp = [[-0.18, 0], [-0.15, 0.09], [-0.10, 0.01], [-0.045, 0],
        [0.045, 0], [0.10, 0.01], [0.15, 0.09], [0.18, 0], [0.15, -0.07],
        [0.10, 0.01], [0.045, 0.025], [-0.045, 0.025], [-0.10, 0.01], [-0.15, -0.07]];
      stroke(torso, clasp.map(([a, dy]) => surfacePoint(a, y + dy * 1.4, 0.47)), 0.075, gold, true);
    }

    const cap = new THREE.Group();
    cap.position.set(0, -0.08, -0.34);
    cap.scale.set(1.95, 1.72, 1.69);
    cap.rotation.set(-0.14, 0, -0.10);
    anchors.head.add(cap);
    oval(cap, scarlet, 0, 0.13, 0, 1.03, 0.67, 0.83);
    const brim = mesh(cap, new THREE.CylinderGeometry(1.01, 0.99, 0.20, 32), gold, 0, 0.07);
    brim.scale.z = 0.81;
    for (const a of [0, Math.PI / 2, Math.PI, Math.PI * 1.5]) {
      const seam = Array.from({ length: 9 }, (_, i) => {
        const elevation = i / 8 * Math.PI / 2;
        return new THREE.Vector3(1.035 * Math.sin(a) * Math.cos(elevation),
          0.13 + 0.67 * Math.sin(elevation), 0.835 * Math.cos(a) * Math.cos(elevation));
      });
      stroke(cap, seam, 0.053, gold);
    }
    oval(cap, gold, 0, 0.82, 0, 0.18, 0.13, 0.18);

    const envelope = new THREE.Group();
    envelope.position.set(0.48, -0.37, 0.29);
    envelope.scale.set(1.38, 1.22, 1.18);
    envelope.rotation.set(-0.06, -0.22, -0.52);
    anchors.rightHand.add(envelope);
    mesh(envelope, new RoundedBoxGeometry(1.27, 1.81, 0.25, 3, 0.085), darkRed);
    mesh(envelope, new RoundedBoxGeometry(1.14, 1.67, 0.12, 3, 0.055), scarlet, 0, 0, 0.12);
    stroke(envelope, [[-0.52, 0.69], [0, 0.38], [0.52, 0.69]].map(([x, y]) =>
      new THREE.Vector3(x, y, 0.18)), 0.035, darkRed);
    const seal = mesh(envelope, new THREE.CylinderGeometry(0.20, 0.20, 0.06, 24), gold, 0, 0.35, 0.20);
    seal.rotation.x = Math.PI / 2;

    const blossom = new THREE.InstancedMesh(new THREE.SphereGeometry(1, 12, 8), gold, 5);
    const petal = new THREE.Object3D();
    for (let i = 0; i < blossom.count; i++) {
      const a = i * Math.PI * 2 / blossom.count;
      petal.position.set(Math.sin(a) * 0.19, -0.30 + Math.cos(a) * 0.19, 0.19);
      petal.rotation.z = -a;
      petal.scale.set(0.078, 0.12, 0.034);
      petal.updateMatrix();
      blossom.setMatrixAt(i, petal.matrix);
    }
    envelope.add(blossom);
    return {};
  },
};
