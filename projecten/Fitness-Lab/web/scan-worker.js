import { regions, xrayReading } from "./regions.js";
import {
  env,
  AutoProcessor,
  AutoTokenizer,
  CLIPTextModelWithProjection,
  CLIPVisionModelWithProjection,
  RawImage,
  softmax,
} from "./ai/transformers.min.js";
env.allowRemoteModels = false;
env.allowLocalModels = true;
env.localModelPath = "/";
env.backends.onnx.wasm.numThreads = 1;
env.backends.onnx.wasm.wasmPaths = {
  mjs: location.origin + "/ai/runtime.js",
  wasm: location.origin + "/ai/ort-wasm-simd-threaded.jsep.wasm",
};
const categories = [
  ["an X-ray radiograph showing bones", "Röntgenfoto", "صورة أشعة", 1],
  ["an MRI or CT scan", "Medische scan", "صورة طبية", 1],
  [
    "a close-up of a blue purple bruise on human skin",
    "Mogelijke bloeduitstorting",
    "كدمة محتملة",
    1,
    "De AI herkent mogelijk een blauw-paarse verkleuring. Dit kan passen bij een kneuzing na een klap of val.",
    "قد يشير اللون الأزرق أو البنفسجي إلى كدمة بعد ضربة أو سقوط.",
  ],
  [
    "a linear cut with separated skin edges",
    "Mogelijke snijwond",
    "جرح قطعي محتمل",
    1,
    "De AI herkent een mogelijke snee in de huid. Hoe diep de wond is, blijft onduidelijk.",
    "قد يظهر شق في الجلد. لا يمكن تحديد عمقه من الصورة.",
  ],
  [
    "a red scraped skin abrasion with superficial scratches",
    "Mogelijke schaafwond",
    "سحجة محتملة",
    1,
    "De huid lijkt plaatselijk rood en geschaafd. De diepte is op de foto moeilijk te beoordelen.",
    "قد يظهر احمرار وكشط في الجلد. يصعب تحديد العمق.",
  ],
  [
    "a close up of swollen and bruised human ankle after a sprain",
    "Mogelijke enkelverzwikking",
    "التواء محتمل في الكاحل",
    1,
    "De AI ziet mogelijk zwelling rond de enkel. Als je door je enkel bent gegaan, kan dit passen bij een verzwikking. Een breuk blijft mogelijk.",
    "قد يظهر تورم حول الكاحل يتوافق مع التواء إذا التوى قدمك. لا يمكن استبعاد كسر.",
    "ankle",
  ],
  [
    "a friction blister filled with fluid on the heel of a foot",
    "Mogelijke blaar",
    "نفطة محتملة",
    1,
    "De AI herkent mogelijk een vochtblaasje op de voet. Dat kan door wrijving ontstaan.",
    "قد تظهر نفطة مملوءة بسائل على القدم بسبب الاحتكاك.",
  ],
  [
    "an open bleeding wound on human skin",
    "Mogelijke open wond",
    "جرح مفتوح محتمل",
    1,
    "De huid lijkt beschadigd. De foto laat niet betrouwbaar zien hoe diep de wond is.",
    "قد يظهر جرح في الجلد. يصعب تحديد عمقه من الصورة.",
  ],
  [
    "a human foot or ankle",
    "Voet of enkel",
    "قدم أو كاحل",
    1,
    null,
    null,
    "ankle",
  ],
  ["a human knee or leg", "Knie of been", "ركبة أو ساق", 1],
  ["a human arm, wrist or hand", "Arm, pols of hand", "ذراع أو معصم أو يد", 1],
  ["a fire with flames and smoke", "Mogelijk brandgevaar", "حريق محتمل", 2],
  [
    "a traffic accident or car crash",
    "Mogelijk verkeersongeval",
    "حادث سير محتمل",
    2,
  ],
  [
    "a person playing sports or exercising",
    "Sport of training",
    "رياضة أو تمرين",
  ],
  ["a portrait of a person", "Portret", "صورة شخصية"],
  ["a pet or animal", "Dier", "حيوان"],
  ["food or a meal", "Eten", "طعام"],
  ["a natural landscape with trees or mountains", "Natuur", "منظر طبيعي"],
  ["a city street or buildings", "Straat of gebouw", "شارع أو مبنى"],
  ["a vehicle", "Voertuig", "مركبة"],
  ["an indoor room with furniture", "Binnenruimte", "مكان داخلي"],
  [
    "a document or screenshot with text",
    "Document of schermafbeelding",
    "مستند أو لقطة شاشة",
  ],
  ["an everyday object or product", "Voorwerp", "غرض يومي"],
  ["an abstract pattern or graphic logo", "Illustratie of logo", "رسم أو شعار"],
];
const anatomy = [
  "knee",
  "ankle",
  "hand",
  "elbow",
  "shoulder",
  "hip",
  "chest",
  "spine",
  "skull",
  "bone",
];
const templates = [
  "X-ray of the PART",
  "bilateral PART radiograph",
  "orthopedic PART surgery xray",
  "frontal view of the PART joint on an x-ray",
];
function describeXray(logits) {
  const averaged = regions.map(
    (_, i) =>
      templates.reduce((sum, _, j) => sum + logits[j * regions.length + i], 0) /
      templates.length,
  );
  logits = averaged;
  const scores = softmax(logits);
  const [best, next] = regions
    .map((region, i) => ({ region, score: scores[i] }))
    .sort((a, b) => b.score - a.score);
  if (
    best.score < 0.45 ||
    best.score - next.score < 0.15 ||
    best.region[0] === "other bones"
  ) {
    const matches = [best, next].filter(
      (m) => m.region[0] !== "other bones" && m.score > 0.12,
    );
    if (!matches.length) return categories[0];
    const names = (index) =>
      matches.map((m) => m.region[index]).join(index === 1 ? " of " : " أو ");
    return [
      "xray",
      "Röntgenfoto · mogelijke regio: " + names(1),
      "صورة أشعة · المنطقة المحتملة: " + names(2),
      1,
      "De beeldkenmerken passen het meest bij deze regio. Een breuk of gescheurde band is met deze beeldherkenning niet vast te stellen of uit te sluiten. Laat de originele opname beoordelen.",
      "هذه أقرب مطابقة لشكل العظام في الصورة. لا تكفي المطابقة لتأكيد أو استبعاد كسر أو تمزق أربطة. اعرض الأشعة الأصلية على مختص.",
    ];
  }

  return xrayReading(best.region);
}
let classifier;
async function load() {
  const path =
    new URL(self.location.href).searchParams.get("variant") === "16"
      ? "ai16"
      : "ai";
  const options = { dtype: "q8", device: "wasm" };
  const [processor, tokenizer, text, vision] = await Promise.all([
    AutoProcessor.from_pretrained(path),
    AutoTokenizer.from_pretrained(path),
    CLIPTextModelWithProjection.from_pretrained(path, options),
    CLIPVisionModelWithProjection.from_pretrained(path, options),
  ]);
  const tokens = tokenizer(
    [
      ...categories.map((row) => "a photo of " + row[0] + "."),
      ...templates.flatMap((template) =>
        anatomy.map((part) => template.replace("PART", part)),
      ),
      ...[
        "MRI scan of the PART",
        "CT scan of the PART",
        "sagittal MRI of the PART",
        "coronal magnetic resonance image of the PART",
      ].flatMap((template) =>
        anatomy.map((part) => template.replace("PART", part)),
      ),
      "radiograph with metallic orthopedic fixation screws or plates",
      "plain bone radiograph without any metal hardware",
    ],
    { padding: true, truncation: true },
  );
  const { text_embeds } = await text(tokens);
  const labels = text_embeds.normalize(2, -1).tolist();
  await text.dispose();
  async function evaluate(image) {
    const input = await processor(image);
    const { image_embeds } = await vision(input);
    const vector = image_embeds.normalize(2, -1).data;
    const logits = labels.map(
      (label) =>
        100 * label.reduce((sum, value, i) => sum + value * vector[i], 0),
    );
    return logits;
  }
  return async (blob) => {
    const image = await RawImage.fromBlob(blob);
    const logits = await evaluate(image);
    const scores = softmax(logits.slice(0, categories.length));
    const ranked = categories
      .map((row, i) => ({ row, score: scores[i] }))
      .sort((a, b) => b.score - a.score);
    const scanScore = scores[0] + scores[1];
    if (ranked[0].row === categories[1] && scanScore >= 0.35) {
      const offset = categories.length + templates.length * regions.length;
      const result = describeXray(logits.slice(offset, -2));
      if (result === categories[0]) return categories[1];
      const names = regions
        .slice(0, -1)
        .filter((part) => result[1].includes(part[1]));
      if (!names.length) return categories[1];
      return [
        "scan",
        "Medische scan · mogelijk " + names.map((p) => p[1]).join(" of "),
        "صورة طبية · ربما " + names.map((p) => p[2]).join(" أو "),
        1,
      ];
    }
    if (ranked[0].row !== categories[0] || scanScore < 0.35)
      return ranked[0].score < 0.24 || ranked[0].score - ranked[1].score < 0.06
        ? [
            "unclear",
            "Geen duidelijke overeenkomst",
            "لا توجد مطابقة واضحة",
            null,
            null,
            null,
            null,
            ranked
              .slice(0, 2)
              .filter((r) => r.score >= 0.12 && r.row[3] !== 2 && !r.row[4])
              .map((r) => r.row.slice(1, 3)),
          ]
        : ranked[0].row;
    const views = [logits];
    for (const start of [0, 0.38]) {
      postMessage({ stage: "detail" });
      const crop = await image.crop([
        Math.floor(start * image.width),
        0,
        Math.floor((start + 0.62) * (image.width - 1)),
        image.height - 1,
      ]);
      views.push(await evaluate(crop));
    }
    const combined = logits.map(
      (_, i) => views.reduce((sum, v) => sum + v[i], 0) / views.length,
    );
    const row = [...describeXray(combined.slice(categories.length))];
    const hardware = views.filter((v) => v.at(-2) - v.at(-1) > 2).length >= 2;
    if (hardware) {
      row[4] =
        "Er lijken metalen onderdelen zichtbaar, mogelijk van een eerdere operatie. " +
        (row[4] || "Laat de opname beoordelen op botletsel.");
      row[5] =
        "تظهر أشكال قد تكون أدوات تثبيت معدنية من عملية سابقة. " +
        (row[5] || "تحتاج العظام إلى تقييم مختص.");
    }
    return row;
  };
}
self.onmessage = async ({ data }) => {
  try {
    classifier ??= await load();
    postMessage({ row: await classifier(data) });
  } catch (error) {
    console.error(error);
    postMessage({ error: true });
  }
};
