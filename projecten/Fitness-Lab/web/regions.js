export const regions = [
  ["knee joint", "Knie", "الركبة"],
  ["foot and ankle", "Voet of enkel", "القدم أو الكاحل"],
  ["wrist and hand", "Hand of pols", "اليد أو المعصم"],
  ["elbow", "Elleboog", "المرفق"],
  ["shoulder", "Schouder", "الكتف"],
  ["pelvis and hips", "Bekken of heup", "الحوض أو الورك"],
  ["chest and lungs", "Borstkas", "الصدر"],
  ["spine", "Wervelkolom", "العمود الفقري"],
  ["skull", "Schedel", "الجمجمة"],
  ["other bones", "Onbekend", "غير محدد"],
];
export function xrayReading(region) {
  const [part, nl, ar] = region;
  const knee = part === "knee joint";
  return [
    "xray",
    nl + " · vermoedelijke röntgenfoto",
    "أشعة سينية محتملة · " + ar,
    1,
    knee
      ? "Een scheur in de voorste kruisband (ACL) of binnenband (MCL) kun je op deze röntgenfoto niet vaststellen of uitsluiten. Een arts kan de stabiliteit onderzoeken en zo nodig een MRI aanvragen."
      : "De AI herkent mogelijk het lichaamsdeel. Laat een arts de opname beoordelen op botletsel.",
    knee
      ? "لا يمكن تأكيد أو استبعاد تمزق الرباط الصليبي الأمامي (ACL) أو الجانبي الداخلي (MCL) بهذه الأشعة. يفحص الطبيب ثبات الركبة وقد يطلب رنينًا مغناطيسيًا."
      : "تعرّف النموذج على منطقة محتملة من الجسم. يحتاج تقييم إصابة العظام إلى قراءة الطبيب.",
  ];
}
