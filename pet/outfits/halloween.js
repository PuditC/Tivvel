export default {
  id: 'halloween',
  build({ THREE, RoundedBoxGeometry, anchors, mesh, oval, panel, ring, stroke,
    surfacePoint, matPhysical }) {
    const { torso, head } = anchors;
    const plum = matPhysical({ color: 0x662e66, roughness: 0.84, sheen: 0.22 });
    const brimFabric = matPhysical({ color: 0x83437c, roughness: 0.79 });
    const band = new THREE.Color(0x41223e);
    const gold = matPhysical({ color: 0xffca46, roughness: 0.52, metalness: 0.15 });
    const neckline = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a));
    const hem = a => 1.26 + 0.16 * Math.cos(a * 12) + 0.12 * (1 - Math.cos(a));
    mesh(torso, panel(-Math.PI, Math.PI, hem, neckline, 0.31, 112, 14), plum);
    stroke(torso, ring(hem, 0.34, 144), 0.095, gold, true);
    stroke(torso, ring(neckline, 0.33), 0.25, brimFabric, true);

    const star = new THREE.Shape();
    for (let i = 0; i < 10; i++) {
      const a = Math.PI / 2 + i * Math.PI / 5;
      const r = i % 2 === 0 ? 0.33 : 0.15;
      if (i === 0) star.moveTo(Math.cos(a) * r, Math.sin(a) * r);
      else star.lineTo(Math.cos(a) * r, Math.sin(a) * r);
    }
    star.closePath();
    const stars = new THREE.InstancedMesh(new THREE.ShapeGeometry(star), gold, 14);
    const mark = new THREE.Object3D();
    for (let i = 0; i < 14; i++) {
      const a = (i + 0.5) * Math.PI / 7;
      mark.position.copy(surfacePoint(a, neckline(a) - 0.52, 0.41));
      mark.rotation.set(-0.10, a, 0.16 * Math.sin(i * 2), 'YXZ');
      mark.updateMatrix();
      stars.setMatrixAt(i, mark.matrix);
    }
    torso.add(stars);

    const hat = new THREE.Group();
    hat.position.set(-0.26, 0.20, -0.43);
    hat.scale.set(1.22, 1.13, 1.14);
    hat.rotation.set(-0.10, 0, -0.13);
    head.add(hat);
    oval(hat, brimFabric, 0, 0, 0, 2.04, 0.23, 1.36);

    const path = new THREE.CatmullRomCurve3([
      [0, 0.02, 0], [-0.03, 0.48, -0.02], [0.15, 1.14, -0.05],
      [0.52, 1.73, -0.12], [0.99, 1.92, -0.14], [1.49, 1.56, -0.12]
    ].map(p => new THREE.Vector3(...p)));
    const positions = [];
    const colors = [];
    const indices = [];
    const forward = new THREE.Vector3(0, 0, 1);
    const sides = 32;
    const rows = 42;
    for (let row = 0; row <= rows; row++) {
      const t = row / rows;
      const center = path.getPoint(t);
      const tangent = path.getTangent(t);
      const across = tangent.clone().cross(forward).normalize();
      const depth = across.clone().cross(tangent).normalize();
      const radius = 0.038 + 1.31 * (1 - t) ** 1.40;
      const color = row >= 2 && row <= 10 ? band : plum.color;
      for (let i = 0; i < sides; i++) {
        const a = i * 2 * Math.PI / sides;
        positions.push(...center.clone().addScaledVector(across, radius * Math.cos(a))
          .addScaledVector(depth, radius * 0.77 * Math.sin(a)));
        colors.push(color.r, color.g, color.b);
        if (row < rows) {
          const p = row * sides + i;
          const next = row * sides + (i + 1) % sides;
          indices.push(p, p + sides, next, next, p + sides, next + sides);
        }
      }
    }
    const crown = new THREE.BufferGeometry();
    crown.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
    crown.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
    crown.setIndex(indices);
    crown.computeVertexNormals();
    mesh(hat, crown, matPhysical({ vertexColors: true, roughness: 0.83 }));
    const buckle = new THREE.Group();
    buckle.position.set(-0.15, 0.36, 0.83);
    buckle.rotation.set(0.31, -0.06, -0.13);
    hat.add(buckle);
    const bucklePath = [[-0.30, -0.20], [0.30, -0.20], [0.30, 0.20], [-0.30, 0.20]]
      .map(([x, y]) => new THREE.Vector3(x, y, 0));
    stroke(buckle, bucklePath, 0.085, gold, true);
    mesh(buckle, new RoundedBoxGeometry(0.37, 0.10, 0.10, 2, 0.04), gold, 0.10);

    const bucket = new THREE.Group();
    bucket.position.set(-0.15, -1.08, 0.25);
    bucket.scale.set(1.43, 1.06, 1.18);
    anchors.leftHand.add(bucket);
    const orange = matPhysical({ color: 0xf49a22, roughness: 0.76 });
    const dark = matPhysical({ color: 0x442220, roughness: 0.80, side: THREE.DoubleSide });
    const lobes = new THREE.InstancedMesh(new THREE.SphereGeometry(1, 12, 8), orange, 9);
    for (let i = 0; i < 9; i++) {
      const a = i * 2 * Math.PI / 9;
      mark.position.set(0.45 * Math.sin(a), 0, 0.39 * Math.cos(a));
      mark.rotation.set(0, a, 0);
      mark.scale.set(0.37, 0.61, 0.36);
      mark.updateMatrix();
      lobes.setMatrixAt(i, mark.matrix);
    }
    bucket.add(lobes);
    oval(bucket, dark, 0, 0.45, 0, 0.55, 0.15, 0.47);
    const handle = Array.from({ length: 13 }, (_, i) => {
      const a = i * Math.PI / 12;
      return new THREE.Vector3(0.68 * Math.cos(a), 0.24 + 0.82 * Math.sin(a), -0.16);
    });
    stroke(bucket, handle, 0.083, dark);
    const candy = new THREE.InstancedMesh(new RoundedBoxGeometry(0.31, 0.32, 0.30, 2, 0.07),
      matPhysical({ color: 0xffffff, roughness: 0.73 }), 4);
    const candyColors = [0xf6bf40, 0xe86d88, 0xa776c8, 0xffefe0];
    for (let i = 0; i < candyColors.length; i++) {
      mark.position.set((i % 2 - 0.5) * 0.43, 0.59 + i * 0.038, i < 2 ? 0.18 : -0.13);
      mark.rotation.set(0.22 * i, 0.3 * i, -0.25 + 0.14 * i);
      mark.scale.setScalar(1);
      mark.updateMatrix();
      candy.setMatrixAt(i, mark.matrix);
      candy.setColorAt(i, new THREE.Color(candyColors[i]));
    }
    bucket.add(candy);

    const face = [
      [[-0.45, 0.05], [-0.15, 0.09], [-0.32, 0.33]],
      [[0.15, 0.09], [0.45, 0.05], [0.32, 0.33]],
      [[-0.44, -0.09], [-0.24, -0.18], [-0.24, -0.25], [-0.12, -0.25],
        [-0.12, -0.19], [0.12, -0.19], [0.12, -0.26], [0.23, -0.25], [0.23, -0.17],
        [0.44, -0.09], [0.33, -0.33], [0.15, -0.40], [-0.15, -0.40], [-0.33, -0.32]]
    ].map(points => {
      const shape = new THREE.Shape(points.map(([x, y]) => new THREE.Vector2(x, y)));
      shape.closePath();
      return shape;
    });
    const cutouts = new THREE.ShapeGeometry(face);
    const vertices = cutouts.getAttribute('position');
    for (let i = 0; i < vertices.count; i++) {
      const x = vertices.getX(i);
      const y = vertices.getY(i);
      vertices.setZ(i, 0.825 - 0.48 * x * x - 0.31 * y * y);
    }
    cutouts.computeVertexNormals();
    mesh(bucket, cutouts, dark);
    return {};
  }
};
