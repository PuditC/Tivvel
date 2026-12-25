export default {
  id: 'night',
  build({ THREE, anchors, mesh, oval, panel, ring, stroke, surfacePoint, matPhysical }) {
    const { torso, head } = anchors;
    const periwinkle = new THREE.Color(0x858fda);
    const stripe = new THREE.Color(0xd4dcff);
    const white = matPhysical({ color: 0xfff8ee, roughness: 0.89 });
    const edging = matPhysical({ color: 0xadb8f0, roughness: 0.80 });
    const blue = matPhysical({ color: 0x4e5d9b, roughness: 0.63 });
    const cloth = matPhysical({ vertexColors: true, roughness: 0.85, sheen: 0.19 });
    const tau = Math.PI * 2;
    const color = new THREE.Color();
    function addStripe(colors, wave) {
      const weight = THREE.MathUtils.smoothstep(wave, 0.51, 0.92);
      color.copy(periwinkle).lerp(stripe, weight);
      colors.push(color.r, color.g, color.b);
    }

    const hem = a => 1.19 + 0.12 * (1 - Math.cos(a));
    const neck = a => anchors.neck.position.y + 0.32 * (1 - Math.cos(a)) - 0.16 * Math.exp(-Math.abs(a) * 7);
    const columns = 192;
    const rows = 16;
    const pajamas = panel(-Math.PI, Math.PI, hem, neck, 0.31, columns, rows);
    const pajamaColors = [];
    for (let row = 0; row <= rows; row++) {
      for (let column = 0; column <= columns; column++) {
        addStripe(pajamaColors, Math.cos(column / columns * tau * 12));
      }
    }
    pajamas.setAttribute('color', new THREE.Float32BufferAttribute(pajamaColors, 3));
    mesh(torso, pajamas, cloth);
    mesh(torso, panel(-Math.PI, Math.PI, a => neck(a) - 0.25, neck, 0.35, 80, 7), edging);
    stroke(torso, ring(a => neck(a) - 0.015, 0.37, 96), 0.14, white, true);
    mesh(torso, panel(-0.095, 0.095, hem, neck, 0.36, 12, 12), edging);
    for (const side of [-1, 1]) {
      const lapel = a => neck(a) - 0.22 - 0.29 * Math.sin((Math.abs(a) - 0.11) / 0.41 * Math.PI);
      const ends = side < 0 ? [-0.52, -0.11] : [0.11, 0.52];
      mesh(torso, panel(...ends, lapel, neck, 0.39, 20, 8), edging);
      const edge = Array.from({ length: 13 }, (_, i) => {
        const a = THREE.MathUtils.lerp(...ends, i / 12);
        return surfacePoint(a, lapel(a), 0.405);
      });
      stroke(torso, edge, 0.061, white);
    }
    for (const y of [1.42, 1.75, 2.08]) {
      oval(torso, blue, ...surfacePoint(-0.11, y, 0.42), 0.136, 0.136, 0.073);
    }

    const cap = new THREE.Group();
    cap.position.set(-0.32, 0.02, -0.42);
    cap.scale.set(1.23, 1.29, 1.16);
    cap.rotation.set(-0.11, 0, -0.08);
    head.add(cap);
    const path = new THREE.CatmullRomCurve3([
      [0, -0.09, 0], [0.08, 0.49, -0.04], [0.48, 1.16, -0.10],
      [1.10, 1.30, -0.09], [1.66, 0.66, 0.01], [1.91, 0.14, 0.18]
    ].map(p => new THREE.Vector3(...p)));
    const profile = new THREE.SplineCurve([
      [1.69, 0], [1.52, 0.20], [1.04, 0.41], [0.65, 0.61], [0.36, 0.80], [0.12, 1]
    ].map(p => new THREE.Vector2(...p)));
    const forward = new THREE.Vector3(0, 0, 1);
    const capPositions = [];
    const capColors = [];
    const indices = [];
    const capRows = 60;
    const sides = 36;
    for (let row = 0; row <= capRows; row++) {
      const t = row / capRows;
      const center = path.getPoint(t);
      const tangent = path.getTangent(t);
      const across = tangent.clone().cross(forward).normalize();
      const depth = across.clone().cross(tangent).normalize();
      const radius = profile.getPoint(t).x;
      for (let i = 0; i < sides; i++) {
        const a = i * tau / sides;
        capPositions.push(...center.clone().addScaledVector(across, radius * Math.cos(a))
          .addScaledVector(depth, radius * 0.77 * Math.sin(a)));
        addStripe(capColors, Math.cos(tau * 4 * t + 0.35 * Math.sin(a)));
        if (row < capRows) {
          const p = row * sides + i;
          const next = row * sides + (i + 1) % sides;
          indices.push(p, p + sides, next, next, p + sides, next + sides);
        }
      }
    }
    const crown = new THREE.BufferGeometry();
    crown.setAttribute('position', new THREE.Float32BufferAttribute(capPositions, 3));
    crown.setAttribute('color', new THREE.Float32BufferAttribute(capColors, 3));
    crown.setIndex(indices);
    crown.computeVertexNormals();
    mesh(cap, crown, cloth);
    const cuff = Array.from({ length: 40 }, (_, i) => {
      const a = i * tau / 40;
      return new THREE.Vector3(1.66 * Math.cos(a), -0.09, 1.27 * Math.sin(a));
    });
    stroke(cap, cuff, 0.24, white, true);
    const tip = path.getPoint(1);
    const pompom = oval(cap, white, tip.x, tip.y - 0.13, tip.z, 0.38, 0.36, 0.36);

    const pillow = new THREE.Group();
    pillow.position.set(0.58, -0.20, 0.34);
    pillow.scale.set(1.45, 1.29, 1.12);
    pillow.rotation.z = -0.10;
    anchors.rightHand.add(pillow);
    const star = new THREE.Shape();
    for (let i = 0; i < 10; i++) {
      const a = Math.PI / 2 + i * Math.PI / 5;
      const radius = i % 2 === 0 ? 0.89 : 0.51;
      const x = radius * Math.cos(a);
      const y = radius * Math.sin(a);
      if (i === 0) star.moveTo(x, y);
      else star.lineTo(x, y);
    }
    star.closePath();
    const pillowGeo = new THREE.ExtrudeGeometry(star, {
      depth: 0.23, bevelEnabled: true, bevelThickness: 0.16, bevelSize: 0.15, bevelSegments: 4
    });
    mesh(pillow, pillowGeo, matPhysical({ color: 0xffce51, roughness: 0.86, sheen: 0.22 }),
      0, 0, -0.115);
    const thread = matPhysical({ color: 0x86583f, roughness: 0.85 });
    for (const side of [-1, 1]) {
      const x = side * 0.27;
      stroke(pillow, [
        new THREE.Vector3(x - 0.11, 0.04, 0.282),
        new THREE.Vector3(x, -0.04, 0.289),
        new THREE.Vector3(x + 0.10, 0.04, 0.282)
      ], 0.035, thread);
    }
    stroke(pillow, [[-0.095, -0.13], [0, -0.19], [0.095, -0.13]]
      .map(([x, y]) => new THREE.Vector3(x, y, 0.287)), 0.031, thread);
    return {
      update(t) {
        pompom.position.x = tip.x + 0.065 * Math.sin(t * 2.7);
        pompom.position.y = tip.y - 0.13 + 0.036 * Math.cos(t * 2.7);
      }
    };
  }
};
