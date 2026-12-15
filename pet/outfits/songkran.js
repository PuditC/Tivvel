export default {
  id: 'songkran',
  build({ THREE, RoundedBoxGeometry, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const teal = matPhysical({ color: 0x087f93, roughness: 0.76 });
    const aqua = matPhysical({ color: 0x21c8d6, roughness: 0.77 });
    const cream = matPhysical({ color: 0xfff6d9, roughness: 0.69 });
    const lens = matPhysical({ color: 0x1f3b48, roughness: 0.43 });
    const yellow = matPhysical({ color: 0xffd041, roughness: 0.66 });
    const blue = matPhysical({ color: 0x219cdd, roughness: 0.63 });
    const orange = matPhysical({ color: 0xff8e32, roughness: 0.64 });
    const water = matPhysical({ color: 0x52cfff, roughness: 0.45 });

    const torso = anchors.torso;
    const neckline = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a)) - 0.06 * Math.exp(-28 * a * a);
    const hem = a => 1.09 + 0.12 * (1 - Math.cos(a));
    const columns = 80;
    const rows = 18;
    const shirt = panel(-Math.PI, Math.PI, hem, neckline, 0.40, columns, rows);
    const uv = [];
    for (let row = 0; row <= rows; row++) {
      for (let column = 0; column <= columns; column++) uv.push(column / columns, row / rows);
    }
    shirt.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));

    const canvas = document.createElement('canvas');
    canvas.width = 2048;
    canvas.height = 128;
    const print = canvas.getContext('2d');
    print.fillStyle = '#19b9cd';
    print.fillRect(0, 0, 2048, 128);
    for (let i = 0; i < 9; i++) {
      const x = (i + 0.5) * 2048 / 9;
      print.save();
      print.translate(x, i % 2 ? 82 : 49);
      print.scale(1.65, 1.25);
      print.rotate(i % 2 ? 0.56 : -0.24);
      for (let petal = 0; petal < 5; petal++) {
        print.rotate(2 * Math.PI / 5);
        print.beginPath();
        print.moveTo(0, 1);
        print.bezierCurveTo(-24, -4, -26, -32, -10, -36);
        print.bezierCurveTo(11, -47, 25, -27, 15, -13);
        print.quadraticCurveTo(10, -5, 0, 1);
        print.fillStyle = petal % 2 ? '#ffd44f' : '#ffe272';
        print.fill();
        print.strokeStyle = '#fff4bb';
        print.lineWidth = 2.5;
        print.stroke();
      }
      print.strokeStyle = '#f79c38';
      print.lineWidth = 4;
      print.beginPath();
      print.moveTo(0, 0);
      print.quadraticCurveTo(7, -8, 13, -17);
      print.stroke();
      print.fillStyle = '#fff1a5';
      print.beginPath();
      print.arc(14, -19, 4.5, 0, Math.PI * 2);
      print.fill();
      print.restore();

      print.fillStyle = '#b2eee4';
      for (const [dx, dy, angle] of [[56, 30, -0.56], [-58, 88, 0.63], [65, 101, 0.45]]) {
        print.beginPath();
        print.ellipse(x + dx, dy, 14, 4, angle, 0, Math.PI * 2);
        print.fill();
      }
    }
    const pattern = new THREE.CanvasTexture(canvas);
    pattern.colorSpace = THREE.SRGBColorSpace;
    pattern.wrapS = THREE.RepeatWrapping;
    const floral = matPhysical({ map: pattern, roughness: 0.87 });
    mesh(torso, shirt, floral);
    stroke(torso, ring(hem, 0.41), 0.092, teal, true);

    for (const side of [-1, 1]) {
      const start = side < 0 ? -1.59 : 0.95;
      const end = side < 0 ? -0.95 : 1.59;
      const cuff = a => 1.78 + 0.24 * Math.pow((Math.abs(a) - 1.28) / 0.33, 2);
      const sleeve = panel(start, end, cuff, a => neckline(a), 0.51, 14, 5);
      const sleeveUV = [];
      for (let row = 0; row <= 5; row++) {
        for (let column = 0; column <= 14; column++) {
          const angle = start + (end - start) * column / 14;
          sleeveUV.push((angle + Math.PI) / (2 * Math.PI), 0.55 + 0.45 * row / 5);
        }
      }
      sleeve.setAttribute('uv', new THREE.Float32BufferAttribute(sleeveUV, 2));
      mesh(torso, sleeve, floral);
      stroke(torso, Array.from({ length: 12 }, (_, i) => {
        const a = start + (end - start) * i / 11;
        return surfacePoint(a, cuff(a), 0.52);
      }), 0.10, teal);

      const lapelBase = a => 1.88 + 0.49 * Math.abs(a) / 0.53
        - 0.23 * Math.exp(-Math.pow((Math.abs(a) - 0.29) / 0.12, 2));
      mesh(torso, panel(side < 0 ? -0.53 : 0, side < 0 ? 0 : 0.53,
        lapelBase, neckline, 0.49, 24, 4), teal);
    }
    mesh(torso, panel(-Math.PI, Math.PI, a => neckline(a) - 0.18, neckline, 0.54, 80, 3), aqua);
    stroke(torso, ring(neckline, 0.50), 0.108, aqua, true);
    const placket = [1.27, 1.50, 1.75, 1.97].map(y => surfacePoint(0, y, 0.49));
    stroke(torso, placket, 0.047, teal);
    oval(torso, cream, ...surfacePoint(0, 1.29, 0.56), 0.10, 0.10, 0.046);

    const glasses = new THREE.Group();
    glasses.position.set(0, 0.27, 0.58);
    glasses.scale.set(1.92, 1.75, 1.45);
    glasses.rotation.set(-0.42, 0, -0.045);
    anchors.head.add(glasses);
    const frameGeo = new RoundedBoxGeometry(0.98, 0.66, 0.24, 4, 0.14);
    const lensGeo = new RoundedBoxGeometry(0.79, 0.49, 0.13, 4, 0.105);
    for (const side of [-1, 1]) {
      const rim = new THREE.Group();
      rim.position.set(side * 0.62, 0, -0.05);
      rim.rotation.set(0, side * 0.16, side * 0.07);
      glasses.add(rim);
      mesh(rim, frameGeo, aqua);
      mesh(rim, lensGeo, lens, 0, 0, 0.095);
      oval(rim, cream, -0.18, 0.11, 0.159, 0.11, 0.045, 0.015).rotation.z = 0.32;
      stroke(glasses, [[1.05, 0.12, -0.08], [1.11, 0.12, -0.38], [1.02, 0.04, -0.69]]
        .map(([x, y, z]) => new THREE.Vector3(side * x, y, z)), 0.067, teal);
    }
    stroke(glasses, [[-0.20, 0.06], [0, 0.13], [0.20, 0.06]]
      .map(([x, y]) => new THREE.Vector3(x, y, 0)), 0.08, aqua);

    const gun = new THREE.Group();
    gun.position.set(-0.49, 0.54, 0.30);
    gun.scale.set(1.30, 1.24, 1.18);
    gun.rotation.set(-0.16, 0.20, -0.22);
    anchors.leftHand.add(gun);
    mesh(gun, new RoundedBoxGeometry(1.66, 0.69, 0.67, 4, 0.22), yellow);
    mesh(gun, new RoundedBoxGeometry(0.54, 0.70, 0.47, 3, 0.15), blue, 0.40, -0.40)
      .rotation.z = 0.24;
    oval(gun, blue, 0.53, 0.19, -0.10, 0.39, 0.26, 0.31);
    mesh(gun, new THREE.CylinderGeometry(0.29, 0.29, 0.23, 24), orange, -0.87, 0.06)
      .rotation.z = Math.PI / 2;
    mesh(gun, new THREE.CylinderGeometry(0.15, 0.15, 0.04, 20), teal, -1.00, 0.06)
      .rotation.z = Math.PI / 2;
    const droplets = new THREE.InstancedMesh(new THREE.SphereGeometry(1, 12, 8), water, 3);
    const drop = new THREE.Object3D();
    for (const [i, x, y, size, angle] of [[0, -1.27, 0.16, 0.17, 1.16],
      [1, -1.48, 0.48, 0.23, 0.86], [2, -1.55, -0.13, 0.19, 1.90]]) {
      drop.position.set(x, y, 0.03);
      drop.rotation.z = angle;
      drop.scale.set(size * 0.53, size, size * 0.51);
      drop.updateMatrix();
      droplets.setMatrixAt(i, drop.matrix);
    }
    gun.add(droplets);
    return { dispose() { pattern.dispose(); } };
  },
};
