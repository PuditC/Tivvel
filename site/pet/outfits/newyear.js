export default {
  id: 'newyear',
  build({ THREE, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const black = matPhysical({ color: 0x24202a, roughness: 0.83 });
    const satin = matPhysical({ color: 0x4b3e4c, roughness: 0.62 });
    const cream = matPhysical({ color: 0xffefcf, roughness: 0.78 });
    const gold = matPhysical({ color: 0xffbf38, roughness: 0.55, metalness: 0.12 });
    const red = matPhysical({ color: 0xf45042, roughness: 0.72 });

    const torso = anchors.torso;
    const collar = angle => anchors.neck.position.y + 0.32 * (1 - Math.cos(angle));
    const hem = angle => 1.09 + 0.12 * (1 - Math.cos(angle));
    mesh(torso, panel(-Math.PI, Math.PI, hem, collar, 0.39, 80, 24), black);
    const shirtBottom = angle => 1.23 + 1.35 * Math.pow(Math.abs(angle) / 0.95, 1.15);
    mesh(torso, panel(-0.95, 0.95, shirtBottom, collar, 0.43, 36), cream);
    for (const side of [-1, 1]) {
      const start = side < 0 ? -0.97 : 0.045;
      const end = side < 0 ? -0.045 : 0.97;
      mesh(torso, panel(start, end, a => shirtBottom(a) - 0.29,
        a => Math.min(collar(a), shirtBottom(a) + 0.07), 0.49, 24, 3), satin);
    }
    stroke(torso, ring(collar, 0.43), 0.15, cream, true);
    stroke(torso, ring(hem, 0.38), 0.12, satin, true);
    for (const side of [-1, 1]) {
      const piping = Array.from({ length: 12 }, (_, i) => {
        const angle = side * (0.19 + i * 0.061);
        return surfacePoint(angle, shirtBottom(angle) - 0.24, 0.50);
      });
      stroke(torso, piping, 0.059, gold);
    }
    const bow = new THREE.Group();
    bow.position.copy(surfacePoint(0, 2.40, 0.66));
    torso.add(bow);
    for (const side of [-1, 1]) {
      oval(bow, gold, side * 0.37, 0, -0.04, 0.40, 0.19, 0.15).rotation.z = side * 0.22;
    }
    oval(bow, gold, 0, 0, 0.08, 0.18, 0.16, 0.15);

    const hat = new THREE.Group();
    hat.position.set(0.15, -0.14, -0.53);
    hat.scale.set(2.65, 1.43, 1.8);
    hat.rotation.set(-0.12, 0, -0.23);
    anchors.head.add(hat);
    // A bent centerline gives the tapered party cone a soft lean.
    const profile = [[0, 0], [0.74, 0], [0.64, 0.20], [0.52, 0.41], [0.40, 0.63],
      [0.28, 0.85], [0.16, 1.07], [0.04, 1.30], [0, 1.33]];
    const cone = new THREE.LatheGeometry(profile.map(([r, y]) => new THREE.Vector2(r, y)), 28);
    const vertices = cone.attributes.position;
    for (let i = 0; i < vertices.count; i++) {
      const y = vertices.getY(i);
      vertices.setX(i, vertices.getX(i) + 0.22 * y * y);
      vertices.setZ(i, vertices.getZ(i) * 0.86 - 0.10 * y * y);
    }
    cone.computeVertexNormals();
    const stride = profile.length;
    cone.clearGroups();
    // Reorder triangles by color so the two cream stripes share a draw call.
    const byColor = [[], []];
    for (let i = 0; i < cone.index.count; i += 6) {
      const band = (i / 6) % (stride - 1);
      byColor[Number(band === 2 || band === 5)].push(...cone.index.array.slice(i, i + 6));
    }
    cone.setIndex(byColor.flat());
    cone.addGroup(0, byColor[0].length, 0);
    cone.addGroup(byColor[0].length, byColor[1].length, 1);
    mesh(hat, cone, [gold, cream]);

    const star = new THREE.Shape();
    for (let i = 0; i < 10; i++) {
      const angle = Math.PI / 2 + i * Math.PI / 5;
      const r = i % 2 ? 0.17 : 0.34;
      star[i === 0 ? 'moveTo' : 'lineTo'](Math.cos(angle) * r, Math.sin(angle) * r);
    }
    star.closePath();
    mesh(hat, new THREE.ExtrudeGeometry(star, {
      depth: 0.10, bevelSize: 0.045, bevelThickness: 0.045, bevelSegments: 3,
    }), gold, 0.39, 1.35, -0.17);

    const popper = new THREE.Group();
    popper.position.set(0.23, 0.27, 0.17);
    popper.scale.setScalar(1.44);
    popper.rotation.set(-0.08, -0.14, -0.63);
    anchors.rightHand.add(popper);
    mesh(popper, new THREE.CylinderGeometry(0.42, 0.13, 1.30, 20), red);
    mesh(popper, new THREE.CylinderGeometry(0.352, 0.286, 0.25, 20), cream, 0, 0.19);
    mesh(popper, new THREE.TorusGeometry(0.37, 0.07, 8, 24), gold, 0, 0.63).rotation.x = Math.PI / 2;
    mesh(popper, new THREE.CylinderGeometry(0.374, 0.374, 0.035, 24), black, 0, 0.625);
    const confetti = new THREE.InstancedMesh(new THREE.BoxGeometry(0.13, 0.25, 0.09), cream, 4);
    const chip = new THREE.Object3D();
    const colors = [0xffc33d, 0xf66a50, 0xffc33d, 0x56c8c0];
    for (const [i, x, y, z] of [[0, -0.40, 0.86, 0.1], [1, -0.17, 1.10, 0.04],
      [2, 0.15, 1.21, -0.04], [3, 0.43, 0.87, 0.05]]) {
      chip.position.set(x, y, z);
      chip.rotation.set(0.16, i * 0.2, (2 - i) * 0.39);
      chip.updateMatrix();
      confetti.setMatrixAt(i, chip.matrix);
      confetti.setColorAt(i, new THREE.Color(colors[i]));
    }
    popper.add(confetti);
    return {};
  },
};
