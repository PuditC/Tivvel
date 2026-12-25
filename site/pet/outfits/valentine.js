export default {
  id: 'valentine',
  build({ THREE, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const rose = matPhysical({ color: 0xd85271, roughness: 0.88 });
    const pink = matPhysical({ color: 0xff7e98, roughness: 0.75 });
    const cream = matPhysical({ color: 0xffeee2, roughness: 0.74 });
    const berry = matPhysical({ color: 0xa92343, roughness: 0.75 });
    const cherry = matPhysical({ color: 0xe7415b, roughness: 0.67 });

    const torso = anchors.torso;
    const neckline = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a));
    const hem = a => 1.09 + 0.12 * (1 - Math.cos(a));
    const rows = 16;
    const columns = 64;
    const sweater = panel(-Math.PI, Math.PI, hem, neckline, 0.40, columns, rows);
    const uv = [];
    for (let row = 0; row <= rows; row++) {
      for (let column = 0; column <= columns; column++) uv.push(column / columns, row / rows);
    }
    sweater.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));

    // Paint interlaced cable columns and ribbing in the fitted panel's UV space.
    const canvas = document.createElement('canvas');
    canvas.width = 1024;
    canvas.height = 128;
    const knit = canvas.getContext('2d');
    knit.fillStyle = '#e76683';
    knit.fillRect(0, 0, 1024, 128);
    knit.lineCap = 'round';
    for (let x = 32; x < 1024; x += 64) {
      knit.strokeStyle = '#ba4665';
      knit.lineWidth = 4;
      for (const edge of [-22, 22]) {
        knit.beginPath();
        knit.moveTo(x + edge, 19);
        knit.lineTo(x + edge, 113);
        knit.stroke();
      }
      for (let y = 15; y < 113; y += 32) {
        for (const side of [-1, 1]) {
          knit.beginPath();
          knit.moveTo(x - side * 10, y);
          knit.bezierCurveTo(x - side * 21, y + 11, x + side * 21, y + 21, x + side * 10, y + 32);
          knit.strokeStyle = '#c24b6a';
          knit.lineWidth = 13;
          knit.stroke();
          knit.strokeStyle = '#ff99af';
          knit.lineWidth = 8;
          knit.stroke();
        }
      }
    }
    for (const [y, height] of [[0, 19], [113, 15]]) {
      knit.fillStyle = '#ed7892';
      knit.fillRect(0, y, 1024, height);
      knit.fillStyle = '#ce5877';
      for (let x = 0; x < 1024; x += 16) knit.fillRect(x, y, 4, height);
    }
    const pattern = new THREE.CanvasTexture(canvas);
    pattern.colorSpace = THREE.SRGBColorSpace;
    pattern.wrapS = THREE.RepeatWrapping;
    mesh(torso, sweater, matPhysical({ map: pattern, roughness: 0.92 }));
    stroke(torso, ring(neckline, 0.43), 0.15, pink, true);
    stroke(torso, ring(hem, 0.41), 0.10, rose, true);

    const heart = new THREE.Shape();
    heart.moveTo(0, -0.94);
    heart.bezierCurveTo(-0.12, -0.79, -1, -0.23, -0.98, 0.30);
    heart.bezierCurveTo(-0.95, 0.80, -0.32, 0.99, 0, 0.54);
    heart.bezierCurveTo(0.32, 0.99, 0.95, 0.80, 0.98, 0.30);
    heart.bezierCurveTo(1, -0.23, 0.12, -0.79, 0, -0.94);
    const badge = mesh(torso, new THREE.ShapeGeometry(heart, 16), cream);
    badge.position.copy(surfacePoint(-0.32, 2.00, 0.47));
    badge.rotation.y = -0.21;
    badge.scale.set(0.53, 0.49, 1);

    const bow = new THREE.Group();
    bow.position.set(0.43, 0.35, -0.26);
    bow.scale.set(2.06, 1.85, 1.65);
    bow.rotation.set(-0.17, -0.08, -0.19);
    anchors.head.add(bow);
    for (const side of [-1, 1]) {
      oval(bow, berry, side * 0.45, 0.01, -0.05, 0.49, 0.33, 0.23).rotation.z = side * 0.35;
      oval(bow, pink, side * 0.45, 0.045, 0.04, 0.44, 0.28, 0.22).rotation.z = side * 0.35;
    }
    oval(bow, cherry, 0, 0.04, 0.17, 0.22, 0.21, 0.18);

    const box = new THREE.Group();
    box.position.set(0.59, -0.28, 0.33);
    box.scale.set(1.29, 1.23, 1.20);
    box.rotation.set(-0.10, -0.23, 0.15);
    anchors.rightHand.add(box);
    const heartBox = new THREE.ExtrudeGeometry(heart, {
      depth: 0.27, bevelSize: 0.08, bevelThickness: 0.065, bevelSegments: 3, curveSegments: 16,
    });
    mesh(box, heartBox, berry, 0, 0, -0.10);
    mesh(box, new THREE.ShapeGeometry(heart, 16), cherry, 0, 0, 0.241).scale.setScalar(0.94);
    const boxRim = heart.getPoints(12).slice(0, -1);
    stroke(box, boxRim.map(p => new THREE.Vector3(p.x * 0.92, p.y * 0.92, 0.249)), 0.037, pink, true);
    stroke(box, [0.49, 0.13, -0.35, -0.78].map(y => new THREE.Vector3(0, y, 0.25)), 0.065, cream);
    for (const side of [-1, 1]) {
      stroke(box, [[0, 0.15], [0.22, 0.40], [0.44, 0.30], [0.38, 0.13], [0, 0.15]]
        .map(([x, y]) => new THREE.Vector3(side * x, y, 0.28)), 0.060, cream);
    }
    oval(box, cream, 0, 0.16, 0.30, 0.11, 0.10, 0.08);
    return { dispose() { pattern.dispose(); } };
  },
};
