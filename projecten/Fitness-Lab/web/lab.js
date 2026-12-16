import { regions, parts } from "./atlas.js";
const $ = (s) => document.querySelector(s),
  lang = $("#lang"),
  t = (n, a) => (lang.value === "ar" ? a : n);
const pages = {
  home: ["Home", "الرئيسية"],
  scan: ["Beeldanalyse", "تحليل الصور"],
  atlas: ["3D-anatomie", "التشريح"],
  compare: ["Vergelijken", "المقارنة"],
  rehab: ["Herstel", "التعافي"],
};
const title = (k) => t(...pages[k]);
let current,
  version = 0,
  views = [],
  selected = "ACL",
  region = "knee",
  isolated = false;
const dispose = () => {
  for (const v of views) v.dispose();
  views = [];
};
function connect() {
  const text = $("textarea").value;
  $("#matches").replaceChildren();
  links($("#matches"), text);
}
function links(host, text) {
  host.querySelectorAll(".related").forEach((el) => el.remove());
  const terms = [
    [/\b(ACL|VKB)\b|voorste kruisband|الصليبي الأمامي/i, "knee", "ACL"],
    [/\bPCL\b|achterste kruisband|الصليبي الخلفي/i, "knee", "PCL"],
    [/\bMCL\b|binnenband|الجانبي الداخلي/i, "knee", "MCL"],
    [/\bLCL\b|buitenband|الجانبي الخارجي/i, "knee", "LCL"],
    [/menisc|هلالي/i, "knee", /latera|خارجي/i.test(text) ? "MNS-L" : "MNS-M"],
    [/shoulder|schouder|كتف|rotator/i, "shoulder", "32544"],
    [/ankle|enkel|كاحل/i, "ankle", "24482"],
    [/hip|heup|ورك/i, "hip", "16586"],
    [/knie|knee|ركب/i, "knee", "FMB"],
  ];
  for (const [re, r, id] of terms)
    if (re.test(text)) {
      const a = document.createElement("a");
      a.className = "related";
      a.href = "#compare/" + r + "/" + id;
      a.textContent =
        t("Bekijk genoemde structuur in 3D · ", "عرض البنية المذكورة · ") +
        t(...parts[id]);
      host.append(a);
    }
}

$("#report input").onchange = async (e) => {
  const f = e.target.files[0];
  if (!f) return;
  if (f.size > 100000) {
    $("#matches").textContent = t("Maximaal 100 kB", "الحد 100 كيلوبايت");
    return;
  }
  $("textarea").value = await f.text();
  connect();
};
$("textarea").oninput = connect;
let stopMotion = () => {};
async function animateKnee(token) {
  const host = $("#art"),
    button = $("#play");
  try {
    const { viewer } = await import("./viewer.js");
    if (token !== version) return;
    const model = await viewer(host, "knee", () => {}, true);
    if (token !== version) {
      model.dispose();
      return;
    }
    host.style.backgroundImage = "none";
    const reduce = matchMedia("(prefers-reduced-motion: reduce)");
    let running = !reduce.matches,
      frame = 0,
      last = 0;
    function step(now) {
      if (!running) return;
      if (now - last > 42) {
        model.controls.autoRotate = true;
        model.controls.autoRotateSpeed = 0.9;
        model.controls.update(Math.min(0.06, (now - last) / 1000));
        last = now;
      }
      frame = requestAnimationFrame(step);
    }
    function update() {
      cancelAnimationFrame(frame);
      button.textContent = running
        ? t("Ⅱ Pauzeren", "Ⅱ إيقاف مؤقت")
        : t("▶ Afspelen", "▶ تشغيل");
      if (running) frame = requestAnimationFrame(step);
    }
    button.hidden = false;
    button.onclick = () => {
      running = !running;
      update();
    };
    const change = () => {
      running = !reduce.matches;
      update();
    };
    reduce.addEventListener("change", change);
    stopMotion = () => {
      running = false;
      cancelAnimationFrame(frame);
      reduce.removeEventListener("change", change);
      model.dispose();
      host.style.backgroundImage = "";
      button.hidden = true;
    };
    update();
  } catch {
    host.style.backgroundImage = "";
  }
}
function home() {
  $(".copy").innerHTML =
    "<small>" +
    t(
      "Sportfysiotherapie · Interactief leren",
      "العلاج الطبيعي الرياضي · تعلم تفاعلي",
    ) +
    "</small><h1>" +
    t("Begrijp je<br><em>blessure.</em>", "افهم<br><em>إصابتك.</em>") +
    "</h1><p>" +
    t(
      "Bekijk je scan, ontdek het gewricht in 3D en volg je herstel.",
      "حلّل صورتك واستكشف المفصل ثلاثي الأبعاد وتابع تعافيك.",
    ) +
    '</p><a class="cta" href="#scan">' +
    t("Foto analyseren", "تحليل صورة") +
    '</a><a href="#atlas">' +
    t("Verken in 3D ↗", "استكشف التشريح ↗") +
    "</a>";
  $(".cards").innerHTML = ["atlas", "compare", "rehab"]
    .map(
      (k, i) =>
        '<a class="card" href="#' +
        k +
        '"><b>↗</b><h3>' +
        title(k) +
        "</h3><p>" +
        [
          t(
            "Van knieband tot schouderspier",
            "من أربطة الركبة إلى عضلات الكتف",
          ),
          t("Bekijk waar een blessure zit", "شاهد موضع الإصابة"),
          t("Pijn, mobiliteit en kracht", "الألم والحركة والقوة"),
        ][i] +
        "</p></a>",
    )
    .join("");
  const video = $("video"),
    play = $("#play");
  function update() {
    play.textContent = video.paused
      ? t("Afspelen", "تشغيل")
      : t("Pauzeren", "إيقاف مؤقت");
  }
  play.onclick = () => (video.paused ? video.play() : video.pause());
  video.onplay = video.onpause = update;
  update();
  video.onerror = () => {
    video.hidden = play.hidden = true;
    $("#art").hidden = false;
  };
  if (
    video.src &&
    !video.hidden &&
    !matchMedia("(prefers-reduced-motion: reduce)").matches
  )
    video.play().catch(update);
  const token = version;
  if (!video.src)
    fetch("sportscan.mp4", { method: "HEAD" })
      .then((r) => {
        if (!r.ok || !r.headers.get("content-type")?.startsWith("video/"))
          return animateKnee(token);
        video.src = "sportscan.mp4";
        video.hidden = play.hidden = false;
        $("#art").hidden = true;
        if (
          current === "home" &&
          !matchMedia("(prefers-reduced-motion: reduce)").matches
        )
          video.play().catch(update);
      })
      .catch(() => animateKnee(token));
}
function options(entries) {
  return entries
    .map(([id, name]) => '<option value="' + id + '">' + name + "</option>")
    .join("");
}
const layers = [
  ["Bot", "عظام"],
  ["Banden", "أربطة"],
  ["Kraakbeen", "غضاريف"],
  ["Pezen", "أوتار"],
  ["Spieren", "عضلات"],
];
const stories = [
  [
    "Een breuk kan pijn en zwelling geven. Bespreek belasting met een behandelaar.",
    "قد يسبب الكسر ألمًا وتورمًا. ناقش التحميل مع المختص.",
  ],
  [
    "Een gedeeltelijke scheur laat een deel van de vezels intact. Bij een volledige scheur is de verbinding onderbroken. Instabiliteit en zwelling zijn mogelijk.",
    "يبقى بعض الألياف متصلًا في التمزق الجزئي وينقطع الاتصال في التمزق الكامل. قد يحدث تورم وعدم ثبات.",
  ],
  [
    "Schade kan pijn en bewegingsbeperking geven. De menisci verdelen de druk tussen bovenbeen en scheenbeen. Gewrichtskraakbeen zorgt voor een glad glijvlak.",
    "قد يسبب التلف ألمًا ومحدودية حركة. توزع الغضاريف الهلالية الضغط ويسهّل الغضروف المفصلي الانزلاق.",
  ],
  [
    "De pezen boven en onder de knieschijf dragen kracht over bij het strekken. Een scheur kan strekken bemoeilijken.",
    "تنقل الأوتار أعلى الرضفة وأسفلها القوة لبسط الركبة. قد يعيق التمزق هذه الحركة.",
  ],
  [
    "Overbelasting of een scheur kan pijn en krachtsverlies geven.",
    "قد يسبب الإجهاد أو التمزق ألمًا وضعفًا.",
  ],
];
function compareLesson(id) {
  if (current !== "compare") return "";
  const type = parts[id][2];
  let text;
  if (id.startsWith("MNS"))
    text = t(
      "Een intacte meniscus verdeelt druk. Bij een scheur kan een deel bewegen en de knie soms blokkeren.",
      "يوزّع الغضروف الهلالي السليم الضغط. وقد يتحرك جزء من الغضروف الممزق ويعيق حركة الركبة.",
    );
  else if (type === 1 || type === 3)
    text = t(
      "Intacte vezels dragen spanning over. Bij een gedeeltelijke scheur blijven sommige vezels verbonden. Bij een volledige scheur is de verbinding onderbroken.",
      "تنقل الألياف السليمة الشد. تبقى بعض الألياف متصلة في التمزق الجزئي وتنقطع في التمزق الكامل.",
    );
  else if (type === 2)
    text = t(
      "Een glad gewrichtsoppervlak helpt bij bewegen. Bij artrose kan het kraakbeen dunner en onregelmatig worden.",
      "يسهل الغضروف الأملس الحركة. قد يرقّ ويتفاوت سطحه مع الفصال العظمي.",
    );
  else if (region === "shoulder" && type === 4)
    text = t(
      "De intacte rotator cuff stabiliseert de schouder. Een peesscheur kan heffen of draaien bemoeilijken. Hier zie je de bijbehorende spier.",
      "تثبت الكفة المدورة الكتف. قد يصعب الرفع أو الدوران عند تمزق الوتر. يظهر هنا موضع العضلة المرتبطة به.",
    );
  else
    text = t(
      "De kleur toont de gekozen structuur aan beide kanten. Er is geen specifieke afwijking ingetekend.",
      "يشير اللون إلى البنية المحددة على الجانبين دون رسم إصابة محددة.",
    );
  return "<p>" + text + "</p>";
}
function explain() {
  const p = parts[selected],
    layer = p[2],
    r = regions[region];
  const intro = p[3]
    ? t(p[3], p[4])
    : region === "shoulder" && layer === 4
      ? t(
          "Deze rotator-cuffspier helpt de bovenarmkop in de kom te stabiliseren.",
          "تساعد عضلة الكفة المدورة على تثبيت رأس العضد في المفصل.",
        )
      : region === "thigh" && layer === 4
        ? t(
            "Deel van de quadriceps die de knie strekt.",
            "جزء من العضلة رباعية الرؤوس التي تبسط الركبة.",
          )
        : layer === 0
          ? t(
              "Onderdeel van het skelet in deze regio.",
              "جزء من الهيكل العظمي في هذه المنطقة.",
            )
          : "";
  const extra = selected.startsWith("MNS")
    ? t(
        "Een scheur kan een haperend gevoel in de knie geven.",
        "قد يسبب التمزق إحساسًا بتعليق الركبة.",
      )
    : "";
  const lesson = compareLesson(selected);
  $("#about").innerHTML =
    lesson +
    "<h3>" +
    t(...p) +
    " · " +
    t(...r) +
    "</h3><p>" +
    intro +
    " " +
    t(...stories[layer]) +
    " " +
    extra +
    "</p><p>" +
    t(
      "Herstel begint met een individuele beoordeling. Bouw beweging en kracht op met je fysiotherapeut.",
      "يبدأ التعافي بتقييم فردي ثم زيادة الحركة والقوة مع أخصائي العلاج الطبيعي.",
    ) +
    '</p><a href="#rehab">' +
    title("rehab") +
    ' ↗</a> · <a target="_blank" rel="noopener" href="https://orthoinfo.aaos.org/en/diseases--conditions/' +
    (region === "shoulder"
      ? "rotator-cuff-tears/"
      : selected.startsWith("MNS")
        ? "meniscus-tears/"
        : "common-knee-injuries/") +
    '">AAOS OrthoInfo ↗</a>';
}
async function atlas(compare, token) {
  const ids = regions[region][4].split(" ");
  if (!ids.includes(selected)) selected = ids[0];
  const host = $("#atlas");
  host.scrollTop = 0;
  isolated = false;
  host.innerHTML =
    '<div class="row"><h2>' +
    title(current) +
    '</h2><button id="expand">' +
    t("Vergroten", "تكبير") +
    '</button><a href="#' +
    (compare ? "atlas" : "compare") +
    "/" +
    region +
    "/" +
    selected +
    '" id="toggle">' +
    title(compare ? "atlas" : "compare") +
    " ↗</a></div><p>" +
    t(
      "Educatief referentiemodel. Geen reconstructie van je scan.",
      "نموذج تعليمي عام وليس إعادة بناء لصورتك.",
    ) +
    '</p><div class="tools"><select aria-label="Regio" id="region">' +
    options(Object.entries(regions).map(([k, v]) => [k, t(...v)])) +
    '</select><select id="structure" aria-label="Structuur">' +
    options(
      ids.map((k) => [
        k,
        t(...parts[k]) + (parts[k][1] && /^[A-Z]{3}$/.test(k) ? " · " + k : ""),
      ]),
    ) +
    '</select><select aria-label="Camera" id="camera">' +
    options(
      t(
        ["Voor", "Achter", "Links", "Rechts", "Boven", "Perspectief"],
        ["أمام", "خلف", "يسار", "يمين", "أعلى", "منظور"],
      ).map((v, i) => [i, v]),
    ) +
    '</select><button id="reset">↺ ' +
    t("Herstel beeld", "إعادة ضبط") +
    '</button></div><div class="views">' +
    Array.from(
      { length: compare ? 2 : 1 },
      (_, i) =>
        '<div class="view"><strong></strong><div class="stage">' +
        t("3D laden…", "جارٍ التحميل…") +
        "</div></div>",
    ).join("") +
    '</div><div class="layers">' +
    [...new Set(ids.map((k) => parts[k][2]))]
      .map(
        (i) =>
          '<label><input type="checkbox" checked id="layer' +
          i +
          '">' +
          t(...layers[i]) +
          "</label>",
      )
      .join("") +
    '</div><div class="tools"><button id="solo">' +
    t("Isoleer", "عزل") +
    "</button><label>" +
    t("Dekking", "عتامة") +
    ' <input id="alpha" type="range" min="5" max="100" value="100"></label>' +
    (compare
      ? '<label><input type="checkbox" id="sync" checked>' +
        t("Camera’s koppelen", "مزامنة") +
        "</label>"
      : "") +
    "</div><p>" +
    t(
      "Sleep om te draaien. Gebruik twee vingers om te zoomen en te verschuiven.",
      "اسحب للتدوير واستخدم إصبعين للتكبير والتحريك.",
    ) +
    "</p>" +
    (compare
      ? "<p>" +
        t(
          "Rood markeert de letsellocatie op dezelfde geometrie. De vorm van een scheur is niet gemodelleerd.",
          "يحدد الأحمر موضع الإصابة على نفس النموذج. شكل التمزق غير ممثل.",
        ) +
        "</p>"
      : "") +
    '<div class="panel" id="about"></div><footer><a href="sources.txt">' +
    t("Modellen en licenties", "المصادر والتراخيص") +
    "</a></footer>";
  $("#region").value = region;
  $("#camera").value = "5";
  $("#region").onchange = (e) =>
    (location.hash = current + "/" + e.target.value);
  $("#expand").onclick = () => {
    const wide = host.classList.toggle("wide");
    $("#expand").textContent = wide
      ? t("Sluiten", "إغلاق")
      : t("Vergroten", "تكبير");
  };
  function paint() {
    $("#structure").value = selected;
    $("#toggle").href =
      "#" + (compare ? "atlas" : "compare") + "/" + region + "/" + selected;
    document.querySelectorAll(".view strong").forEach((el, i) => {
      el.style.color = compare ? (i ? "#ff8b89" : "#6ce0ad") : "#77cbff";
      el.textContent =
        (compare
          ? i
            ? t("Letsellocatie", "موضع الإصابة")
            : t("Referentie", "المرجع")
          : t("Selectie", "المحدد")) +
        " · " +
        t(...parts[selected]);
    });
    views.forEach((v, i) => {
      for (const o of v.objects) {
        const layer = parts[o.name][2],
          hit = o.name === selected;
        o.visible = $("#layer" + layer).checked && (!isolated || hit);
        const m = o.material;
        m.color.set(
          hit
            ? compare
              ? i
                ? 0xf24848
                : 0x26cf89
              : 0x2698ff
            : [0xe6d6ba, 0xe8c69b, 0x93bed1, 0xe8d8ae, 0xad5447][layer],
        );
        m.opacity = hit ? Number($("#alpha").value) / 100 : compare ? 0.15 : 1;
        m.transparent = m.opacity < 1;
        m.depthWrite = !m.transparent;
        m.needsUpdate = true;
      }
      v.draw();
    });
    explain();
  }
  function pick(id) {
    selected = id;
    $("#layer" + parts[id][2]).checked = true;
    paint();
  }
  $("#structure").onchange = (e) => pick(e.target.value);
  $(".layers").onchange = paint;
  $("#alpha").oninput = paint;
  $("#sync")?.addEventListener("change", () =>
    views[0]?.controls.dispatchEvent({ type: "change" }),
  );
  $("#solo").onclick = () => {
    isolated = !isolated;
    $("#solo").textContent = isolated
      ? t("Alles tonen", "إظهار الكل")
      : t("Isoleer", "عزل");
    paint();
  };
  $("#camera").onchange = (e) => views.forEach((v) => v.view(+e.target.value));
  $("#reset").onclick = () => {
    $("#camera").value = "5";
    views.forEach((v) => v.view());
  };
  paint();
  try {
    const { viewer } = await import("./viewer.js");
    for (const stage of host.querySelectorAll(".stage")) {
      const v = await viewer(stage, region, pick);
      if (token !== version) {
        v.dispose();
        return;
      }
      views.push(v);
    }
    let lock = false;
    views.forEach((v, i) =>
      v.controls.addEventListener("change", () => {
        if (lock || !$("#sync")?.checked) return;
        lock = true;
        const other = views[1 - i];
        other.camera.position.copy(v.camera.position);
        other.controls.target.copy(v.controls.target);
        other.controls.update();
        other.draw();
        lock = false;
      }),
    );
    paint();
  } catch {
    if (token === version)
      host
        .querySelectorAll(".stage")
        .forEach(
          (el) =>
            (el.textContent = t(
              "3D niet beschikbaar. Lees de uitleg hieronder.",
              "العرض غير متاح. اقرأ الشرح أدناه.",
            )),
        );
  }
}
let records = [];
try {
  records = JSON.parse(sessionStorage.getItem("sportscan-log") || "[]").filter(
    (r) => Array.isArray(r) && r.length === 4,
  );
} catch {}
function rehab() {
  const labels = t(
    ["Datum", "Pijn (0–10)", "Buiging (°)", "Belasting (kg)"],
    ["التاريخ", "الألم (٠–١٠)", "الثني (°)", "الحمل (كغ)"],
  );
  $("#rehab").innerHTML =
    "<h1>" +
    title("rehab") +
    "</h1><p>" +
    t(
      "Meet telkens dezelfde beweging. Deze gegevens blijven in dit tabblad tot je het sluit.",
      "سجّل نفس الحركة في كل مرة. تبقى البيانات حتى إغلاق التبويب.",
    ) +
    '</p><div class="panel"><h3>' +
    t("Knie · voortgang", "الركبة · التقدم") +
    '</h3><form class="tools">' +
    labels
      .map(
        (v, i) =>
          "<label>" +
          v +
          '<input required type="' +
          (i ? "number" : "date") +
          '" ' +
          (i ? 'min="0" step="0.1" max="' + [0, 10, 180, 1000][i] + '"' : "") +
          "></label>",
      )
      .join("") +
    '<button class="primary">' +
    t("Opslaan", "حفظ") +
    "</button></form><table><thead><tr>" +
    labels.map((v) => "<th>" + v + "</th>").join("") +
    '</tr></thead><tbody></tbody></table></div><div class="panel"><h3>' +
    t("Terug naar sport", "العودة للرياضة") +
    "</h3>" +
    t(
      "Beweeglijkheid|Bespreek met je fysiotherapeut welke bewegingen zijn toegestaan. Bij een hielschuif glijdt de hiel over de ondergrond om de knie te buigen.;Kracht|Noteer bij dezelfde oefening de weerstand en hoe je knie reageert.;Sportbelasting|Bespreek kracht, stabiliteit en sporttaken met je behandelaar voordat je hervat.",
      "الحركة|ناقش الحركات المسموحة مع المختص. في تمرين انزلاق الكعب يتحرك الكعب على السطح لثني الركبة.;القوة|سجل المقاومة واستجابة الركبة لنفس التمرين.;العودة|ناقش القوة والثبات ومتطلبات الرياضة مع المختص قبل العودة.",
    )
      .split(";")
      .map(
        (s) =>
          "<details><summary>" + s.replace("|", "</summary>") + "</details>",
      )
      .join("") +
    "</div>";
  const date = $("form input");
  date.valueAsDate = new Date();
  function list() {
    const body = $("tbody");
    body.replaceChildren();
    records.forEach((r, i) => {
      const tr = body.insertRow();
      r.forEach((v) => (tr.insertCell().textContent = v));
      const b = document.createElement("button");
      b.textContent = "×";
      b.ariaLabel = t("Verwijder", "حذف");
      b.onclick = () => {
        records.splice(i, 1);
        list();
      };
      tr.insertCell().append(b);
    });
    try {
      sessionStorage.setItem("sportscan-log", JSON.stringify(records));
    } catch {}
  }
  $("form").onsubmit = (e) => {
    e.preventDefault();
    records.unshift(
      [...$("form").querySelectorAll("input")].map((x) => x.value),
    );
    list();
  };
  list();
}
function route() {
  const [key, r, id] = location.hash.slice(1).split("/");
  current = Object.hasOwn(pages, key) ? key : "home";
  stopMotion();
  stopMotion = () => {};
  version++;
  dispose();
  $("video").pause();
  $("#atlas").classList.remove("wide");
  $("nav").innerHTML = Object.keys(pages)
    .map(
      (k) =>
        '<a class="' +
        (k === current ? "active" : "") +
        '" href="#' +
        k +
        '">' +
        title(k) +
        "</a>",
    )
    .join("");
  document
    .querySelectorAll("main")
    .forEach(
      (el) =>
        (el.hidden = el.id !== (current === "compare" ? "atlas" : current)),
    );
  $("#report").hidden = current !== "scan";
  $("#report h2").textContent = t(
    "Structuren uit een verslag",
    "مصطلحات التقرير",
  );
  $("textarea").placeholder = t(
    "Plak tekst of open een .txt-bestand. Ook uitgesloten letsels kunnen als zoekterm verschijnen.",
    "الصق التقرير أو اختر ملفًا نصيًا. قد تظهر مصطلحات ينفيها التقرير.",
  );
  connect();
  if (current === "home") home();
  if (current === "scan") window.scrollTo(0, 0);
  if (current === "rehab") rehab();
  if (["atlas", "compare"].includes(current)) {
    region = Object.hasOwn(regions, r) ? r : "knee";
    selected = id || regions[region][4].split(" ")[0];
    atlas(current === "compare", version);
  }
  window.scrollTo(0, 0);
}
lang.addEventListener("change", () => {
  try {
    localStorage.setItem("sportscan-lang", lang.value);
  } catch {}
  route();
});
try {
  if (localStorage.getItem("sportscan-lang") === "ar") {
    lang.value = "ar";
    lang.dispatchEvent(new Event("change"));
  } else route();
} catch {
  route();
}
window.onhashchange = route;
document.addEventListener("keydown", (e) => {
  if (e.key === "Escape") $("#atlas").classList.remove("wide");
});
