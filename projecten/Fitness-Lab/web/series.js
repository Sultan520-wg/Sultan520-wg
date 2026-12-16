import { regions } from "./regions.js";
import { attach } from "./inline.js";
const $ = (s) => document.querySelector(s);
const t = (n, a) => ($("#lang").value === "ar" ? a : n);
async function encode(file) {
  const img = await createImageBitmap(file);
  try {
    const c = document.createElement("canvas"),
      scale = Math.min(1, 768 / Math.max(img.width, img.height));
    c.width = Math.max(1, Math.round(img.width * scale));
    c.height = Math.max(1, Math.round(img.height * scale));
    c.getContext("2d").drawImage(img, 0, 0, c.width, c.height);
    return c.toDataURL("image/jpeg", 0.94).split(",")[1];
  } finally {
    img.close();
  }
}
async function request(payload) {
  const response = await fetch("/medgemma", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-Language": $("#lang").value,
    },
    body: JSON.stringify(payload),
    signal: AbortSignal.timeout(490000),
  });
  if (!response.ok) throw Error(String(response.status));
  const data = await response.json();
  if (
    !data.answer ||
    data.truncated ||
    (payload.images && data.count !== payload.images.length)
  )
    throw Error("incomplete");
  return data.answer;
}
async function recognize(files, status, variant) {
  const worker = new Worker("scan-worker.js?variant=" + variant, {
    type: "module",
  });
  const rows = [];
  try {
    for (const { file } of files) {
      status.textContent =
        t(
          "CLIP B/" + variant + " · Foto ",
          "CLIP B/" + variant + " · الصورة ",
        ) +
        (rows.length + 1) +
        "/" +
        files.length;
      const jpeg = await encode(file).catch(() => {
        throw Error("decode:" + rows.length);
      });
      const blob = await (await fetch("data:image/jpeg;base64," + jpeg)).blob();
      rows.push(
        await new Promise((resolve, reject) => {
          const timer = setTimeout(() => reject(Error("timeout")), 150000);
          worker.onerror = () => {
            clearTimeout(timer);
            reject(Error("worker"));
          };
          worker.onmessage = ({ data }) => {
            if (data.stage) return;
            clearTimeout(timer);
            if (data.error) reject(Error("model"));
            else resolve(data.row);
          };
          worker.postMessage(blob);
        }),
      );
    }
    return rows;
  } finally {
    worker.terminate();
  }
}
export function series() {
  const root = $("#results");
  root.innerHTML =
    '<div class="thumbnails"></div><div class="tools"><button id="analyze" class="primary"></button><button id="clearStudy"></button></div><p role="status"></p><div id="summary"></div>';
  const files = [],
    status = root.querySelector("[role=status]"),
    summary = $("#summary"),
    run = $("#analyze"),
    clear = $("#clearStudy");
  let localRows = null;
  let busy = false,
    groups = [],
    answer = "";
  const hashes = new Set();
  async function checkDuplicates() {
    hashes.clear();
    for (const file of files) {
      const hash = await crypto.subtle.digest(
        "SHA-256",
        await file.file.arrayBuffer(),
      );
      const key = new Uint8Array(hash).join(",");
      if (hashes.has(key)) throw Error("duplicate");
      hashes.add(key);
    }
  }
  function invalidate() {
    summary.cleanup?.();
    summary.replaceChildren();
    localRows = null;
    groups = [];
    answer = "";
    status.textContent = "";
  }
  function render() {
    root.classList.toggle("analyzing", busy);
    $("#intro").textContent = t(
      "Twee lokale AI-modellen vergelijken je beelden. Kies 1–20 foto’s van dezelfde klacht.",
      "يقارن نموذجان محليان صورك. أضف من صورة إلى ٢٠ صورة للحالة نفسها.",
    );
    run.textContent =
      t("Beelden vergelijken", "مقارنة الصور") + " (" + files.length + ")";
    clear.textContent = t("Wissen", "مسح الصور");
    clear.disabled = run.disabled = busy || !files.length;
    $("#pick").disabled = $("#lang").disabled = busy;
    $(".thumbnails").replaceChildren(
      ...files.map(({ url, file }, i) => {
        const btn = document.createElement("button"),
          img = new Image();
        img.src = url;
        img.alt = file.name;
        btn.disabled = busy;
        btn.title = t("Verwijderen", "حذف") + " " + file.name;
        btn.append(img, document.createTextNode(i + 1 + " ×"));
        btn.onclick = () => {
          URL.revokeObjectURL(url);
          files.splice(i, 1);
          invalidate();
          render();
        };
        return btn;
      }),
    );
    if (localRows || answer) {
      summary.cleanup?.();
      summary.className = "panel";
      summary.innerHTML = "<h2></h2><p></p><small></small>";
      const label = (row) => {
        if (row?.[0] === "unclear" && row[7].length)
          return (
            t("Zwakke overeenkomst: ", "تشابه ضعيف: ") +
            row[7].map((pair) => t(...pair)).join(" / ")
          );
        return row ? t(row[1], row[2]) : t("Onzeker", "غير واضح");
      };
      const agreed = [];
      const lines = files.map((file, i) => {
        const [left, right] = localRows.map((rows) => rows?.[i]);
        const same =
          left && right && left[0] !== "unclear" && left[1] === right[1];
        const prefix = files.length > 1 ? i + 1 + ". " : "";
        if (same) {
          agreed.push(label(left));
          return (
            prefix +
            t("Beide modellen herkennen: ", "اتفق النموذجان على: ") +
            label(left)
          );
        }
        if (localRows.every((r) => !r))
          return (
            prefix +
            t("Beide modellen niet beschikbaar", "النموذجان غير متاحين")
          );
        if (localRows.includes(null))
          return (
            prefix +
            t("Eén model beschikbaar · ", "نموذج واحد متاح · ") +
            label(left || right)
          );
        const reliable = [left, right].filter(
          (row) => row && row[0] !== "unclear",
        );
        const shared = regions
          .slice(0, -1)
          .filter(
            (part) =>
              reliable.length === 2 &&
              reliable.every((row) =>
                row[1].toLowerCase().includes(part[1].toLowerCase()),
              ),
          );
        if (shared.length === 1) {
          const name = t(shared[0][1], shared[0][2]);
          agreed.push(name);
          return (
            prefix +
            t("Mogelijke regio: ", "المنطقة المحتملة: ") +
            name +
            t(
              ". Beide modellen noemen deze regio, maar verschillen in de details.",
              " . اتفق النموذجان على احتمال هذه المنطقة واختلفا في التفاصيل.",
            )
          );
        }
        if (reliable.length === 1)
          return (
            prefix +
            t("Eén model herkent mogelijk ", "أحد النموذجين يرجّح ") +
            label(reliable[0]) +
            t(". Het andere model is onzeker.", "؛ النموذج الآخر غير متأكد.")
          );
        if (reliable.length === 2)
          return (
            prefix +
            t("De modellen verschillen: ", "اختلف النموذجان: ") +
            label(left) +
            " / " +
            label(right)
          );
        const hints = [
          ...new Set(
            [left, right]
              .flatMap((row) => row?.[7] || [])
              .map((pair) => t(...pair)),
          ),
        ];
        return (
          prefix +
          (hints.length
            ? t("Zwakke overeenkomst: ", "تشابه ضعيف: ") + hints.join(" / ")
            : t("Geen betrouwbare match.", "لا توجد مطابقة موثوقة.")) +
          t(
            " Gebruik de originele opname zonder schermranden of tekst, met het hele gewricht in beeld.",
            " استخدم الصورة الأصلية للمفصل بالكامل دون حواف الشاشة أو نصوص.",
          )
        );
      });
      summary.querySelector("h2").textContent = t("Conclusie", "الخلاصة");
      summary.querySelector("p").textContent = lines.join("\n");
      summary.querySelector("small").textContent = t(
        "Beeldherkenning kan letsel niet bevestigen of uitsluiten. Laat medische beelden beoordelen door een arts.",
        "لا يؤكد التصنيف وجود إصابة ولا ينفيها. اعرض الصور الطبية على الطبيب.",
      );
      const details = document.createElement("details");
      details.innerHTML = "<summary></summary>";
      details.firstChild.textContent = t(
        "Resultaten per model",
        "نتيجة كل نموذج",
      );
      localRows.forEach((rows, i) => {
        const p = document.createElement("p");
        p.textContent =
          "CLIP ViT-B/" +
          [32, 16][i] +
          " · " +
          (rows
            ? rows.map(label).join(" / ")
            : t("Niet beschikbaar", "غير متاح"));
        details.append(p);
      });
      summary.append(details);
      if (answer) {
        const note = document.createElement("p");
        note.textContent = "MedGemma · " + answer;
        summary.append(note);
      }
      if (groups.length > 1)
        groups.forEach((g, i) => {
          const detail = document.createElement("details"),
            label = document.createElement("summary"),
            body = document.createElement("p");
          label.textContent =
            t("Beelden ", "الصور ") +
            (5 * i + 1) +
            "–" +
            Math.min(files.length, 5 * i + 5);
          body.textContent = g;
          detail.append(label, body);
          summary.append(detail);
        });
      attach(summary, answer || agreed.join(". "));
      if (!summary.querySelector(".inline3d")) {
        const atlas = document.createElement("a");
        atlas.href = "#atlas";
        atlas.textContent = t(
          "Zelf een gewricht bekijken in 3D ↗",
          "اختر مفصلًا لعرضه ثلاثي الأبعاد ↗",
        );
        summary.append(atlas);
      }
    } else summary.className = "";
  }
  clear.onclick = () => {
    files.splice(0).forEach((f) => URL.revokeObjectURL(f.url));
    invalidate();
    render();
  };
  run.onclick = async () => {
    if (busy || !files.length) return;
    if (answer) invalidate();
    if (localRows) {
      localRows = null;
      summary.cleanup?.();
      summary.replaceChildren();
    }
    busy = true;
    render();
    status.className = "processing";
    let index = 0;
    try {
      await checkDuplicates();
      const models = [];
      for (const variant of [32, 16]) {
        try {
          models.push(await recognize(files, status, variant));
        } catch (error) {
          if (error.message.startsWith("decode")) throw error;
          models.push(null);
        }
      }
      localRows = models;
      if (location.port !== "8083") {
        status.textContent = "";
        return;
      }
      const count = Math.ceil(files.length / 5);
      for (let i = groups.length; i < count; i++) {
        const images = [];
        for (
          index = i * 5;
          index < Math.min(files.length, i * 5 + 5);
          index++
        ) {
          status.textContent =
            t("Beeld voorbereiden ", "تجهيز الصورة ") +
            (index + 1) +
            "/" +
            files.length;
          try {
            images.push(await encode(files[index].file));
          } catch {
            throw Error("decode");
          }
        }
        status.textContent =
          t("MedGemma analyseert groep ", "يحلل MedGemma المجموعة ") +
          (i + 1) +
          "/" +
          count +
          t(" · Dit kan enkele minuten duren.", " · قد يستغرق ذلك عدة دقائق.");
        groups.push(await request({ images }));
      }
      status.textContent = t("Samenvatting maken…", "دمج التقارير…");
      answer = count === 1 ? groups[0] : await request({ reports: groups });
      status.textContent = "";
    } catch (e) {
      if (
        e.message === "503" ||
        e.name === "TypeError" ||
        e.name === "TimeoutError"
      ) {
        status.textContent = t(
          "MedGemma offline · lokale uitkomst hieronder",
          "MedGemma غير متاح · النتيجة المحلية أدناه",
        );
        return;
      }
      status.textContent =
        e.message === "429"
          ? t(
              "MedGemma is nog bezig met een ander rapport.",
              "النموذج مشغول بتقرير آخر.",
            )
          : e.message === "incomplete"
            ? t(
                "Het antwoord is afgebroken. Probeer minder beelden tegelijk.",
                "انقطع الرد. جرّب عددًا أقل من الصور.",
              )
            : e.message === "duplicate"
              ? t(
                  "Dezelfde foto is meermaals toegevoegd. Verwijder dubbele beelden.",
                  "أضفت الصورة نفسها أكثر من مرة. احذف الصور المكررة.",
                )
              : e.message.startsWith("decode")
                ? t(
                    "Verwijder onleesbare foto ",
                    "احذف الصورة غير المقروءة رقم ",
                  ) +
                  (Number(e.message.split(":")[1] ?? index) + 1)
                : t(
                    "Rapport niet voltooid. Probeer opnieuw. Voltooide groepen zijn bewaard.",
                    "لم يكتمل التقرير. أعد المحاولة لاستكمال المجموعات المتبقية.",
                  );
    } finally {
      busy = false;
      status.className = "";
      render();
    }
  };
  return {
    render,
    add(input) {
      if (busy || !input.length) return;
      if (input.length + files.length > 20) {
        status.textContent = t(
          "Maximaal 20 beelden. Selecteer minder foto's.",
          "الحد ٢٠ صورة. اختر عددًا أقل.",
        );
        return;
      }
      invalidate();
      for (const file of input)
        files.push({ file, url: URL.createObjectURL(file) });
      render();
    },
  };
}
