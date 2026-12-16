import { parts, regions } from "./atlas.js";
const t = (n, a) => (document.documentElement.lang === "ar" ? a : n);
const rules = [
  [
    /\b(ACL|VKB)\b|voorste kruisband|anterior cruciate|الصليبي (?:الأمامي|الامامي)/i,
    "knee",
    "ACL",
  ],
  [
    /\bPCL\b|achterste kruisband|posterior cruciate|الصليبي الخلفي/i,
    "knee",
    "PCL",
  ],
  [/\bMCL\b|binnenband|medial collateral|الجانبي الداخلي/i, "knee", "MCL"],
  [/\bLCL\b|buitenband|lateral collateral|الجانبي الخارجي/i, "knee", "LCL"],
  [/medial\w* menisc|هلالي الداخلي/i, "knee", "MNS-M"],
  [/lateral\w* menisc|هلالي الخارجي/i, "knee", "MNS-L"],
  [/patella(?:r tendon|pees)|وتر الرضفة/i, "knee", "PTL"],
  [/tibial plateau|tibiaplateau|الهضبة الظنبوبية/i, "knee", "TBB"],
  [/distal\w* femur|الطرف السفلي لعظم الفخذ/i, "knee", "FMB"],
  [/patella|knieschijf|رضفة/i, "knee", "PTB"],
  [/clavicl|sleutelbeen|ترقو/i, "shoulder", "13322"],
  [/scapul|schouderblad|لوح الكتف/i, "shoulder", "13395"],
  [/proximal\w* humer|bovenarmkop|رأس العضد/i, "shoulder", "23130"],
  [/supraspinatus|فوق الشوكة/i, "shoulder", "32544"],
  [/infraspinatus|تحت الشوكة/i, "shoulder", "32547"],
  [/schouder|shoulder|كتف|rotator cuff/i, "shoulder"],
  [/knie|knee|ركب|menisc|هلالي/i, "knee"],
  [/ankle|enkel|كاحل/i, "ankle"],
  [/heup|\bhip\b|ورك/i, "hip"],
  [/elleboog|elbow|مرفق/i, "elbow"],
  [/lumbar|lumbaal|قطني/i, "spine"],
];
function identify(text) {
  const clauses = text.split(/[.!?؟؛;\n]/);
  const matches = [];
  for (const [re, region, id] of rules) {
    for (const line of clauses.filter((s) => re.test(s))) {
      const negative =
        /\b(no|without|geen|niet|intact|normal|normaal|absent|exclude\w*)\b|لا |لم |بدون|ينفي|غير مكسور|غير مقطوع|سليم|طبيعي|استبعاد|دون |ليس/i.test(
          line,
        );
      const tear =
        /ruptu|ruptuur|scheur|gescheurd|tear|torn|تمزق|تمزّق|انقطاع|قطع|مقطوع/i.test(
          line,
        );
      const fracture = /fractur|fractu|breuk|gebroken|كسر|مكسور/i.test(line);
      const injury = !negative && id && (parts[id][2] === 0 ? fracture : tear);
      const complete =
        injury &&
        tear &&
        /^(ACL|PCL|MCL|LCL)$/.test(id) &&
        /volledig|complete\b|full.thickness|كامل/i.test(line) &&
        !/partial|parti[eë]|جزئي|incomplete/i.test(line);
      matches.push({
        region,
        id,
        injury,
        complete,
        partial: injury && tear && /^(ACL|PCL|MCL|LCL)$/.test(id) && /partial|parti[eë]|gedeeltelijk|جزئي/i.test(line),
        score: injury ? 3 : id && !negative ? 2 : 1,
      });
    }
  }
  return matches.sort((a, b) => b.score - a.score)[0];
}
export function attach(card, text) {
  card.cleanup?.();
  card.querySelector(".inline3d")?.remove();
  const result = identify(text);
  if (!result || !card.isConnected) return;
  const { region } = result;
  const manual = region === "knee" && card.dataset.example;
  const id = manual ? manual.split(":")[0] : result.id;
  const injury = Boolean(manual || result.injury);
  const complete = manual ? manual.endsWith(":full") : result.complete;
  const bone = region === "knee" && id && parts[id][2] === 0;
  const fracture =
    bone && (manual ? manual.endsWith(":fracture") : result.injury);
  const partial = manual ? manual.endsWith(":partial") : result.partial;
  const damage = fracture
    ? "fracture"
    : complete
      ? "full"
      : partial
        ? "partial"
        : null;
  const paired = region === "knee" || injury;
  const block = document.createElement("div");
  block.className = "inline3d";
  const label = id ? t(...parts[id]) : t(...regions[region]);
  const caption = fracture
    ? t(
        "De breuklijn en afstand tussen de delen zijn schematisch. Ze tonen geen gemeten breukpatroon.",
        "خط الكسر والمسافة بين الجزأين مثال توضيحي، ولا يمثلان قياسًا من صورة المريض.",
      )
    : partial
      ? t(
          "De inkeping laat zien hoe bij een gedeeltelijke scheur een deel verbonden blijft.",
          "توضح الفجوة الجانبية كيف يبقى جزء من الرباط متصلًا في التمزق الجزئي.",
        )
      : complete
        ? t(
            "De opening illustreert een volledige scheur. Plaats en vorm zijn schematisch.",
            "الفجوة تشرح معنى القطع الكامل. موضعها وشكلها توضيحيان.",
          )
        : injury
          ? t(
              "Rood markeert de gekozen structuur. De precieze beschadiging is niet ingetekend.",
              "الأحمر يوضح البنية المعنية، وشكل الإصابة ومكانها الدقيق غير ممثلين.",
            )
          : t(
              "De regio is herkend. Er is geen specifieke scheur of breuk gemarkeerd.",
              "تعرّفنا على المنطقة. لم نحدد تمزقًا أو كسرًا بعينه.",
            );
  block.innerHTML =
    '<h3></h3><div class="views"></div><p></p><div class="tools"><button type="button"></button><a></a></div>';
  block.querySelector("h3").textContent =
    t("3D bij deze analyse · ", "شرح التحليل ثلاثي الأبعاد · ") + label;
  block.querySelector("p").textContent =
    (manual
      ? t(
          "Zelf gekozen voorbeeld, geen bevinding uit het verslag. ",
          "مثال اخترته للشرح وليس نتيجة التحليل. ",
        )
      : "") +
    caption +
    " " +
    t(
      "Educatief model, geen reconstructie van jouw scan.",
      "النموذج تعليمي ولا يعيد بناء صورتك الشخصية.",
    );
  const link = block.querySelector("a");
  link.href =
    "#" + (injury ? "compare" : "atlas") + "/" + region + (id ? "/" + id : "");
  link.textContent = t("Open in de atlas ↗", "فتح في الأطلس ↗");
  const reset = block.querySelector("button");
  reset.textContent = t("Herstel beeld", "إعادة ضبط");
  if (region === "knee") {
    const chooser = document.createElement("select");
    chooser.ariaLabel = t("Vergelijking kiezen", "اختيار المقارنة");
    chooser.add(new Option(t("Volgens het verslag", "حسب التقرير"), ""));
    for (const key of regions.knee[4].split(" ")) {
      const name = t(...parts[key]);
      chooser.add(new Option(t("Voorbeeld · ", "مثال · ") + name, key));
      if (parts[key][2] === 0)
        chooser.add(
          new Option(t("Breuk · ", "كسر · ") + name, key + ":fracture"),
        );
      if (["ACL", "PCL", "MCL", "LCL"].includes(key))
        chooser.add(
          new Option(
            t("Gedeeltelijke scheur · ", "تمزق جزئي · ") + name,
            key + ":partial",
          ),
        );
      if (["ACL", "PCL", "MCL", "LCL"].includes(key))
        chooser.add(
          new Option(
            t("Volledige scheur · ", "قطع كامل · ") + name,
            key + ":full",
          ),
        );
    }
    chooser.value = manual || "";
    chooser.onchange = () => {
      card.dataset.example = chooser.value;
      attach(card, text);
    };
    block.querySelector(".tools").prepend(chooser);
    if (bone && !fracture) {
      const demo = document.createElement("button");
      demo.textContent = t("Toon voorbeeldbreuk", "عرض مثال للكسر");
      demo.onclick = () => {
        chooser.value = id + ":fracture";
        chooser.onchange();
      };
      block.querySelector(".tools").prepend(demo);
    }
  }
  const stages = [];
  for (const side of paired ? [0, 1] : [0]) {
    const panel = document.createElement("div");
    panel.className = "view";
    const heading = document.createElement("strong");
    heading.textContent = !paired
      ? label
      : !side
        ? t("Gezonde referentie", "النموذج السليم")
        : manual
          ? t("Voorbeeld van letsel", "مثال توضيحي للإصابة")
          : injury
            ? t("Mogelijk letsel", "الإصابة المحتملة")
            : t("Volgens het verslag", "حسب التقرير");
    heading.style.color = !paired
      ? "#82d4ff"
      : !side
        ? "#73e3b2"
        : injury
          ? "#ff9996"
          : "#82d4ff";
    const stage = document.createElement("div");
    stage.className = "stage";
    stage.textContent = t("3D laden…", "جارٍ تحميل النموذج…");
    if (side && damage)
      heading.textContent += fracture
        ? t(" · Breuk", " · كسر")
        : partial
          ? t(" · Gedeeltelijke scheur", " · تمزق جزئي")
          : t(" · Volledige scheur", " · قطع كامل");
    panel.append(heading, stage);
    block.querySelector(".views").append(panel);
    stages.push(stage);
  }
  card.append(block);
  let views = [],
    generation = 0;
  function release() {
    generation++;
    views.forEach((v) => v.dispose());
    views = [];
  }
  card.cleanup = () => {
    observer.disconnect();
    release();
  };
  reset.onclick = () => views.forEach((v) => v.view());
  const observer = new IntersectionObserver(
    async ([entry]) => {
      if (!entry.isIntersecting) {
        release();
        return;
      }
      const token = ++generation;
      try {
        const { viewer } = await import("./viewer.js");
        for (const [side, stage] of stages.entries()) {
          if (token !== generation) return;
          const v = await viewer(stage, region, (name) => {
            link.href = "#atlas/" + region + "/" + name;
            link.textContent = t(...parts[name]) + " ↗";
          });
          if (token !== generation) {
            v.dispose();
            return;
          }
          views.push(v);
          for (const o of v.objects) {
            const m = o.material;
            if (o.name === id && (injury || side || !paired)) {
              m.color.set(injury ? (side ? 0xf44545 : 0x2ad69d) : 0x249cff);
              if (damage && side) illustrateDamage(o, damage);
            } else if (id && (injury || side || !paired)) {
              m.transparent = true;
              m.opacity = 0.22;
              m.depthWrite = false;
            }
          }
          if (views.length === 2) {
            v.camera.position.copy(views[0].camera.position);
            v.controls.target.copy(views[0].controls.target);
            v.controls.update();
          }
          v.draw();
        }
        let syncing = false;
        views.forEach((v, i) =>
          v.controls.addEventListener("change", () => {
            const other = views[1 - i];
            if (!other || syncing) return;
            syncing = true;
            other.camera.position.copy(v.camera.position);
            other.controls.target.copy(v.controls.target);
            other.controls.update();
            other.draw();
            syncing = false;
          }),
        );
      } catch {
        if (generation === token) {
          release();
          stages.forEach(
            (s) =>
              (s.textContent = t("3D niet beschikbaar", "تعذر عرض النموذج")),
          );
        }
      }
    },
    { rootMargin: "180px" },
  );
  observer.observe(block);
}

// Cut the example in mesh coordinates so it stays aligned as the camera moves.
// The source atlas geometry is shared and must remain intact.
function illustrateDamage(mesh, kind) {
  const { geometry, material, name } = mesh;
  geometry.computeBoundingBox();
  const { min, max } = geometry.boundingBox;
  const center = min.clone().lerp(max, 0.5);
  const size = max.clone().sub(min);
  const fracture = kind === "fracture";
  if (fracture) {
    // Keep the illustrative cut close to the joint end of the long bones.
    if (name === "FMB") center.z = min.z + size.z * 0.32;
    if (name === "TBB" || name === "FBB") center.z = max.z - size.z * 0.32;
    material.color.set(0xf1c4a4);
  }
  material.onBeforeCompile = (shader) => {
    shader.uniforms.cutCenter = { value: center };
    shader.uniforms.cutSize = { value: size };
    shader.vertexShader =
      "varying vec3 localPoint;\n" +
      shader.vertexShader.replace(
        "#include <begin_vertex>",
        "#include <begin_vertex>\nlocalPoint=position;",
      );
    const cut = fracture
      ? "float line = p.z - 0.21*p.x - 0.105*abs(p.x+0.07) + 0.025*sin(23.0*p.x) + 0.014*sin(39.0*p.x+3.0*p.y); float gap=0.034;"
      : "float line=p.z+0.055*sin(14.0*p.x); float gap=0.083;";
    const edge =
      kind === "partial"
        ? "max(abs(line)-gap,(p.x-0.04)*0.45)"
        : "abs(line)-gap";
    shader.fragmentShader =
      "varying vec3 localPoint; uniform vec3 cutCenter; uniform vec3 cutSize;\n" +
      shader.fragmentShader.replace(
        "#include <color_fragment>",
        "#include <color_fragment>\nvec3 p=(localPoint-cutCenter)/cutSize; " +
          cut +
          " float edge=" +
          edge +
          "; if(edge<0.0) discard; diffuseColor.rgb=mix(vec3(1.0,0.012,0.006),diffuseColor.rgb,smoothstep(0.022,0.085,edge));",
      );
  };
  material.customProgramCacheKey = () => kind;
  material.needsUpdate = true;
}
