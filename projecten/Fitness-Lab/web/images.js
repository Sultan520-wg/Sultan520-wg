import { series } from "./series.js";

const $ = (s) => document.querySelector(s);
const t = (nl, ar) => ($("#lang").value === "nl" ? nl : ar);
const study = series();
function render() {
  document.documentElement.dir = t("ltr", "rtl");
  document.documentElement.lang = $("#lang").value;
  $("#question").textContent = t(
    "Welke blessure kan dit zijn?",
    "ما الإصابة المحتملة؟",
  );
  $("#intro").textContent = t(
    "Voeg een scherpe foto toe. De AI zoekt naar zichtbare tekenen van letsel. De kleuren geven aandachtspunten aan, geen medische ernstscore.",
    "أضف صورة واضحة لعرض تفسير محتمل لعلامات الإصابة الظاهرة. الألوان للتنبيه فقط ولا تحدد شدة الإصابة.",
  );
  $("#pick").textContent = t("＋ Foto’s toevoegen", "＋ إضافة صور");
  $("section p").textContent = t(
    "Sleep of plak hier je foto’s · JPG, PNG, WebP",
    "أو اسحبها هنا · JPG، PNG، WebP",
  );
  $("footer span").textContent = t(
    "Je foto’s blijven op dit apparaat.",
    "صورك تبقى على جهازك.",
  );
  study.render();
}
const add = study.add;
$("#lang").onchange = render;
$("#pick").onclick = () => $("#scan input").click();
$("#scan input").onchange = (e) => {
  add(e.target.files);
  e.target.value = "";
};
const area = $("section");
area.ondragover = (e) => {
  e.preventDefault();
  area.classList.add("over");
};
area.ondragleave = () => area.classList.remove("over");
area.ondrop = (e) => {
  e.preventDefault();
  area.classList.remove("over");
  add(e.dataTransfer.files);
};
render();
document.addEventListener("paste", (event) => {
  const files = Array.from(event.clipboardData.files).filter((file) =>
    file.type.startsWith("image/"),
  );
  if (files.length) {
    location.hash = "scan";
    add(files);
  }
});
