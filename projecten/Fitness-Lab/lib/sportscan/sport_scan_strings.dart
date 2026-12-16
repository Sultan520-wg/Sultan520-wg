/// English, Dutch and Arabic copy for the SportScan Lab teaching interface.
/// Arabic layout direction is provided by Flutter's locale delegates.
class SportScanStrings {
  const SportScanStrings(this.languageCode);

  final String languageCode;

  String text(String key, [Map<String, Object?> values = const {}]) {
    var value = _catalog[languageCode]?[key] ?? _catalog['en']![key] ?? key;
    for (final entry in values.entries) {
      value = value.replaceAll('{${entry.key}}', '${entry.value}');
    }
    return value;
  }

  static const supportedLanguageCodes = <String>['nl', 'ar'];

  static const Map<String, Map<String, String>> _catalog = {
    'en': {
      'appName': 'SportScan Lab',
      'tagline': 'Learn to read with care.',
      'heroTitle': 'Two reads. One learning moment.',
      'heroBody':
          'Compare independent image interpretations, inspect where they diverge, then reveal the teaching reference.',
      'educationBadge': 'FOR SPORTS PHYSIOTHERAPY STUDENTS',
      'language': 'Language',
      'demoMode': 'Free demo',
      'liveMode': 'Live analysis',
      'demoNoCost': 'Saved example · no upload · no API charge',
      'liveCostNotice':
          'Live requests send the image to your configured providers and may incur provider charges. The server blocks requests after its daily limit.',
      'caseTitle': 'Choose a teaching case',
      'caseGainTitle': 'A subtle finding',
      'caseGainSubtitle': 'The readings surface different clues',
      'caseMissTitle': 'Agreement can still be wrong',
      'caseMissSubtitle': 'Both saved readings miss the reference finding',
      'syntheticLabel': 'Original synthetic teaching image · no patient data',
      'uploadedImage': 'Selected image',
      'uploadedLabel': 'User-selected image · not saved by this app',
      'selectImage': 'Choose JPG or PNG',
      'replaceImage': 'Choose another image',
      'imageFileHint': 'JPG or PNG · up to 12 MB',
      'imageMissing': 'Choose an image before comparing.',
      'imageInvalid': 'Choose a valid JPG or PNG image under 12 MB.',
      'questionInvalid': 'Enter a clear question of at least 8 characters.',
      'questionLabel': 'Shared question',
      'questionDefault':
          'Describe the visible bones and alignment. Note any possible fracture, how certain it is, and what cannot be assessed from this image.',
      'questionHint': 'Ask both models the same focused question…',
      'compareAction': 'Compare readings',
      'comparing': 'Reading the image independently…',
      'loadingDemo': 'Opening the saved example readings…',
      'workingNote':
          'The two providers receive the same image and question. The reference stays on this device.',
      'quotaLoading': 'Checking live allowance…',
      'quotaRemaining': '{count} live comparisons left today',
      'quotaEmpty':
          'Today’s live comparison allowance is used. No model request was sent.',
      'quotaUnavailable':
          'Could not confirm the live allowance. No model request was sent.',
      'serverUnavailable':
          'Live providers are not configured on this server yet.',
      'connectLive': 'Connect live server',
      'manageConnection': 'Server settings',
      'connectionTitle': 'Connect the analysis server',
      'connectionBody':
          'Enter the HTTPS endpoint and access token supplied by your instructor or server administrator. Provider API keys belong on the server.',
      'endpointLabel': 'Comparison endpoint',
      'tokenLabel': 'Server access token',
      'connectionSave': 'Save connection',
      'connectionInvalid':
          'Enter an HTTPS endpoint and a valid access token. HTTP is allowed only on localhost for development.',
      'connectionSaved': 'Server connection saved securely on this device.',
      'connectionRequired':
          'Connect the live server before requesting an analysis.',
      'disconnect': 'Disconnect',
      'disconnected': 'The live server has been disconnected.',
      'refreshQuota': 'Refresh live allowance',
      'cancel': 'Cancel',
      'resultTitle': 'Combined learning summary',
      'sharedTitle': 'Both models mentioned',
      'differencesTitle': 'Where the readings differ',
      'limitsTitle': 'Not assessable here',
      'noShared':
          'No identical observation wording was found in both readings.',
      'noDifferences':
          'No wording-level difference was identified. Agreement is not proof of correctness.',
      'noLimitations':
          'The models did not list a specific limitation. Image quality and clinical context still matter.',
      'modelA': 'Model A',
      'modelB': 'Model B',
      'originalTitle': 'Original model readings',
      'openOriginal': 'Open original readings',
      'closeOriginal': 'Close original readings',
      'referenceTitle': 'Teaching reference',
      'referenceReveal': 'Reveal teaching reference',
      'referenceHide': 'Hide teaching reference',
      'referenceComparison': 'Compare with each reading',
      'referenceTeachingOnly':
          'Scripted teaching key for this synthetic case; it is not an actual radiology report.',
      'referenceNeverSent':
          'This reference was kept out of both model requests.',
      'referenceModelA': 'Against Model A',
      'referenceModelB': 'Against Model B',
      'referenceCombined': 'Against the combined summary',
      'demoResultBadge': 'SAVED DEMO ANSWERS',
      'liveResultBadge': 'LIVE MODEL OUTPUT',
      'partialTitle': 'Comparison incomplete',
      'partialBody':
          'Only {model} returned a reading. The other model did not respond, so no combined conclusion was produced.',
      'partialQuota': 'This attempt used one of today’s live comparisons.',
      'certaintyPossible': 'Possible',
      'certaintyLikely': 'Likely',
      'certaintyHigh': 'High confidence stated by model',
      'certaintyUnclear': 'Indeterminate',
      'disclaimer':
          'Learning aid only. Not a diagnosis or treatment recommendation. A model’s “likely” or “high confidence” wording is not clinical confirmation.',
      'privacyWarning':
          'Live mode sends the selected image to the configured model providers. Use teaching images with permission; remove names, dates, and other identifiers. Do not upload identifiable patient studies.',
      'clear': 'Clear result',
      'referenceLabel': 'Reference',
      'gainShared':
          'The ankle mortise and overall alignment are described as maintained.',
      'gainA1':
          'A small fragment near the lateral malleolus is called a possible avulsion fragment; its age is uncertain.',
      'gainB1':
          'Mild lateral soft-tissue fullness is mentioned; no acute fracture is identified, but a tiny fragment is not excluded.',
      'gainALimit':
          'Whether the small fragment is old or acute cannot be determined from this view alone.',
      'gainBLimit':
          'Ligament injury and the cause of the soft-tissue fullness cannot be assessed on this image.',
      'gainReference':
          'Teaching key: the synthetic image includes a small fragment below the lateral malleolus. The key treats it as an indeterminate avulsion-type fragment and does not date it as acute.',
      'gainCompare':
          'Model A raised the fragment; Model B did not call an acute fracture but preserved the uncertainty. The combined view makes that uncertainty visible instead of turning either statement into a confirmed diagnosis.',
      'missShared':
          'Both saved readings describe the ankle alignment as maintained and report no acute fracture.',
      'missA1': 'No acute fracture is identified.',
      'missB1': 'No acute fracture or dislocation is identified.',
      'missALimit':
          'The subtle distal fibular cortical detail is not discussed.',
      'missBLimit':
          'The subtle distal fibular cortical detail is not discussed.',
      'missReference':
          'Teaching key: this synthetic example contains a fine cortical break at the distal fibula, intended to represent a nondisplaced fracture. The saved model readings both miss it.',
      'missCompare':
          'This is deliberate concordance without correctness: both saved readings miss the same subtle teaching finding. The reference exposes why agreement alone cannot establish that an image is normal.',
      'uploadImage': 'Upload an image',
      'demoCaseReady': 'Example ready',
      'noResult': 'Run a comparison to see the readings here.',
      'modelError':
          'The live comparison could not be completed. Check the server connection and try again.',
      'todayQuota': 'Daily live limit: {used} of {limit} used',
      'demoQuestionLocked':
          'The saved demo answers match the teaching question shown here.',
    },
    'nl': {
      'appName': 'SportScan Lab',
      'tagline': 'Leer zorgvuldig interpreteren.',
      'heroTitle': 'Twee lezingen. Eén leermoment.',
      'heroBody':
          'Vergelijk onafhankelijke beeldinterpretaties, bekijk waar ze uiteenlopen en onthul daarna de onderwijsreferentie.',
      'educationBadge': 'VOOR STUDENTEN SPORTFYSIOTHERAPIE',
      'language': 'Taal',
      'demoMode': 'Gratis demo',
      'liveMode': 'Live analyse',
      'demoNoCost': 'Opgeslagen voorbeeld · geen upload · geen API-kosten',
      'liveCostNotice':
          'Live verzoeken sturen de afbeelding naar de ingestelde aanbieders en kunnen kosten veroorzaken. De server blokkeert verzoeken na de daglimiet.',
      'caseTitle': 'Kies een onderwijscasus',
      'caseGainTitle': 'Een subtiele bevinding',
      'caseGainSubtitle':
          'De lezingen halen verschillende aanwijzingen naar voren',
      'caseMissTitle': 'Overeenstemming kan toch fout zijn',
      'caseMissSubtitle':
          'Beide opgeslagen lezingen missen de referentiebevinding',
      'syntheticLabel':
          'Zelfgemaakte synthetische onderwijsafbeelding · geen patiëntgegevens',
      'uploadedImage': 'Gekozen afbeelding',
      'uploadedLabel': 'Zelfgekozen afbeelding · niet opgeslagen door deze app',
      'selectImage': 'Kies JPG of PNG',
      'replaceImage': 'Kies een andere afbeelding',
      'imageFileHint': 'JPG of PNG · maximaal 12 MB',
      'imageMissing': 'Kies eerst een afbeelding.',
      'imageInvalid':
          'Kies een geldige JPG- of PNG-afbeelding kleiner dan 12 MB.',
      'questionInvalid': 'Vul een duidelijke vraag van minstens 8 tekens in.',
      'questionLabel': 'Gedeelde vraag',
      'questionDefault':
          'Beschrijf de zichtbare botten en stand. Noem een mogelijke fractuur, hoe zeker die is en wat op deze afbeelding niet beoordeeld kan worden.',
      'questionHint': 'Stel beide modellen dezelfde gerichte vraag…',
      'compareAction': 'Lezingen vergelijken',
      'comparing': 'De beelden worden onafhankelijk beoordeeld…',
      'loadingDemo': 'Opgeslagen voorbeeldlezingen openen…',
      'workingNote':
          'Beide aanbieders ontvangen dezelfde afbeelding en vraag. De referentie blijft op dit apparaat.',
      'quotaLoading': 'Beschikbare live analyses controleren…',
      'quotaRemaining': 'Vandaag nog {count} live vergelijkingen',
      'quotaEmpty':
          'De live daglimiet is bereikt. Er is geen modelverzoek verzonden.',
      'quotaUnavailable':
          'De live limiet kon niet worden gecontroleerd. Er is geen modelverzoek verzonden.',
      'serverUnavailable':
          'Live modellen zijn nog niet ingesteld op deze server.',
      'connectLive': 'Live server koppelen',
      'manageConnection': 'Serverinstellingen',
      'connectionTitle': 'Verbind de analyseserver',
      'connectionBody':
          'Vul het HTTPS-adres en toegangstoken in dat je van je docent of serverbeheerder kreeg. API-sleutels van aanbieders horen op de server.',
      'endpointLabel': 'Vergelijkingsadres',
      'tokenLabel': 'Servertoegangstoken',
      'connectionSave': 'Verbinding opslaan',
      'connectionInvalid':
          'Vul een HTTPS-adres en geldig toegangstoken in. HTTP mag alleen lokaal tijdens ontwikkeling.',
      'connectionSaved': 'Serververbinding veilig opgeslagen op dit apparaat.',
      'connectionRequired':
          'Koppel de live server voordat je een analyse aanvraagt.',
      'disconnect': 'Ontkoppelen',
      'disconnected': 'De live server is ontkoppeld.',
      'refreshQuota': 'Live limiet vernieuwen',
      'cancel': 'Annuleren',
      'resultTitle': 'Gecombineerde leersamenvatting',
      'sharedTitle': 'Beide modellen noemden',
      'differencesTitle': 'Waar de lezingen verschillen',
      'limitsTitle': 'Hier niet te beoordelen',
      'noShared':
          'Er is geen identieke formulering van een bevinding in beide lezingen gevonden.',
      'noDifferences':
          'Er is geen verschil in bewoording vastgesteld. Overeenstemming bewijst geen juistheid.',
      'noLimitations':
          'De modellen noemden geen specifieke beperking. Beeldkwaliteit en klinische context blijven van belang.',
      'modelA': 'Model A',
      'modelB': 'Model B',
      'originalTitle': 'Oorspronkelijke modellezingen',
      'openOriginal': 'Oorspronkelijke lezingen openen',
      'closeOriginal': 'Oorspronkelijke lezingen sluiten',
      'referenceTitle': 'Onderwijsreferentie',
      'referenceReveal': 'Onderwijsreferentie tonen',
      'referenceHide': 'Onderwijsreferentie verbergen',
      'referenceComparison': 'Vergelijk met elke lezing',
      'referenceTeachingOnly':
          'Vooraf geschreven onderwijsantwoord bij deze synthetische casus; geen echt radiologieverslag.',
      'referenceNeverSent':
          'Deze referentie is niet naar de modellen gestuurd.',
      'referenceModelA': 'Vergeleken met model A',
      'referenceModelB': 'Vergeleken met model B',
      'referenceCombined': 'Vergeleken met de samenvatting',
      'demoResultBadge': 'OPGESLAGEN DEMOANTWOORDEN',
      'liveResultBadge': 'LIVE MODELOUTPUT',
      'partialTitle': 'Vergelijking niet compleet',
      'partialBody':
          'Alleen {model} gaf een lezing. Het andere model reageerde niet; daarom is er geen gecombineerde conclusie.',
      'partialQuota':
          'Deze poging heeft één live vergelijking van vandaag gebruikt.',
      'certaintyPossible': 'Mogelijk',
      'certaintyLikely': 'Waarschijnlijk',
      'certaintyHigh': 'Model geeft hoge zekerheid aan',
      'certaintyUnclear': 'Niet te bepalen',
      'disclaimer':
          'Alleen een leermiddel. Geen diagnose of behandeladvies. “Waarschijnlijk” of “hoge zekerheid” van een model is geen klinische bevestiging.',
      'privacyWarning':
          'Live modus stuurt de gekozen afbeelding naar de ingestelde modellen. Gebruik toegestane onderwijsbeelden en verwijder namen, datums en andere identificerende gegevens. Upload geen herkenbare patiëntbeelden.',
      'clear': 'Resultaat wissen',
      'referenceLabel': 'Referentie',
      'gainShared':
          'De enkelvork en algemene uitlijning worden als behouden beschreven.',
      'gainA1':
          'Een klein fragment bij de laterale malleolus wordt mogelijk een avulsiefragment genoemd; de ouderdom is onzeker.',
      'gainB1':
          'Lichte zwelling aan de buitenzijde wordt genoemd; geen acute fractuur gezien, maar een heel klein fragment is niet uitgesloten.',
      'gainALimit':
          'Op basis van alleen deze opname is niet vast te stellen of het kleine fragment oud of acuut is.',
      'gainBLimit':
          'Bandletsel en de oorzaak van de zwelling zijn op deze afbeelding niet te beoordelen.',
      'gainReference':
          'Onderwijssleutel: de synthetische afbeelding bevat een klein fragment onder de laterale malleolus. De sleutel beschouwt dit als een onbepaald avulsieachtig fragment en dateert het niet als acuut.',
      'gainCompare':
          'Model A benoemt het fragment; model B stelt geen acute fractuur vast, maar houdt de onzekerheid open. De combinatie maakt die onzekerheid zichtbaar zonder een van beide uitspraken als bevestigde diagnose te presenteren.',
      'missShared':
          'Beide opgeslagen lezingen beschrijven de enkelstand als behouden en melden geen acute fractuur.',
      'missA1': 'Er wordt geen acute fractuur vastgesteld.',
      'missB1': 'Er wordt geen acute fractuur of luxatie vastgesteld.',
      'missALimit':
          'Het subtiele corticale detail van de distale fibula wordt niet besproken.',
      'missBLimit':
          'Het subtiele corticale detail van de distale fibula wordt niet besproken.',
      'missReference':
          'Onderwijssleutel: dit synthetische voorbeeld bevat een fijne corticale onderbreking in de distale fibula, bedoeld als een niet-verplaatste fractuur. Beide opgeslagen modellezingen missen deze.',
      'missCompare':
          'Dit is opzettelijke overeenstemming zonder juistheid: beide opgeslagen lezingen missen dezelfde subtiele onderwijsbevinding. De referentie laat zien waarom overeenstemming alleen niet bewijst dat een afbeelding normaal is.',
      'uploadImage': 'Afbeelding uploaden',
      'demoCaseReady': 'Voorbeeld klaar',
      'noResult': 'Voer een vergelijking uit om de lezingen hier te zien.',
      'modelError':
          'De live vergelijking is niet gelukt. Controleer de serververbinding en probeer opnieuw.',
      'todayQuota': 'Daglimiet live: {used} van {limit} gebruikt',
      'demoQuestionLocked':
          'De opgeslagen demoantwoorden horen bij de onderwijsvraag die hier staat.',
    },
    'ar': {
      'appName': 'SportScan Lab',
      'tagline': 'تعلّم القراءة بحذر.',
      'heroTitle': 'قراءتان. وفرصة واحدة للتعلّم.',
      'heroBody':
          'قارن تفسيرين مستقلين للصورة، وافحص مواضع الاختلاف، ثم اكشف المرجع التعليمي.',
      'educationBadge': 'لطلاب العلاج الطبيعي الرياضي',
      'language': 'اللغة',
      'demoMode': 'عرض تجريبي مجاني',
      'liveMode': 'تحليل مباشر',
      'demoNoCost': 'مثال محفوظ · دون رفع صورة · دون تكلفة API',
      'liveCostNotice':
          'يرسل التحليل المباشر الصورة إلى المزوّدين المضبوطين وقد يترتب عليهما رسوم. يوقف الخادم الطلبات بعد بلوغ الحد اليومي.',
      'caseTitle': 'اختر حالة تعليمية',
      'caseGainTitle': 'علامة دقيقة',
      'caseGainSubtitle': 'تُظهر القراءتان دلائل مختلفة',
      'caseMissTitle': 'قد يكون الاتفاق خاطئًا أيضًا',
      'caseMissSubtitle': 'تفوت القراءتان المحفوظتان العلامة المرجعية',
      'syntheticLabel': 'صورة تعليمية اصطناعية أصلية · لا تتضمن بيانات مرضى',
      'uploadedImage': 'الصورة المحددة',
      'uploadedLabel': 'صورة اختارها المستخدم · لا يحفظها التطبيق',
      'selectImage': 'اختر JPG أو PNG',
      'replaceImage': 'اختر صورة أخرى',
      'imageFileHint': 'JPG أو PNG · حتى ١٢ ميغابايت',
      'imageMissing': 'اختر صورة قبل المقارنة.',
      'imageInvalid': 'اختر صورة JPG أو PNG صالحة وحجمها أقل من ١٢ ميغابايت.',
      'questionInvalid': 'اكتب سؤالًا واضحًا لا يقل عن ٨ أحرف.',
      'questionLabel': 'السؤال نفسه للنموذجين',
      'questionDefault':
          'صِف العظام والمحاذاة الظاهرة. اذكر أي كسر محتمل ودرجة اليقين وما لا يمكن تقييمه من هذه الصورة.',
      'questionHint': 'اطرح السؤال المحدد نفسه على النموذجين…',
      'compareAction': 'قارن القراءتين',
      'comparing': 'يقرأ كل نموذج الصورة بشكل مستقل…',
      'loadingDemo': 'جارٍ فتح القراءات التعليمية المحفوظة…',
      'workingNote':
          'يتلقى المزوّدان الصورة والسؤال نفسيهما. يبقى المرجع على هذا الجهاز.',
      'quotaLoading': 'جارٍ التحقق من رصيد التحليل المباشر…',
      'quotaRemaining': 'تبقّى {count} مقارنات مباشرة اليوم',
      'quotaEmpty':
          'اكتمل الحد اليومي للتحليل المباشر. لم يُرسل أي طلب إلى النماذج.',
      'quotaUnavailable':
          'تعذّر تأكيد الرصيد المباشر. لم يُرسل أي طلب إلى النماذج.',
      'serverUnavailable':
          'لم يتم إعداد مزوّدي التحليل المباشر على هذا الخادم بعد.',
      'connectLive': 'اتصل بخادم التحليل',
      'manageConnection': 'إعدادات الخادم',
      'connectionTitle': 'اتصال بخادم التحليل',
      'connectionBody':
          'أدخل عنوان HTTPS ورمز الوصول الذي زوّدك به المدرّس أو مسؤول الخادم. يجب حفظ مفاتيح المزوّد على الخادم.',
      'endpointLabel': 'نقطة نهاية المقارنة',
      'tokenLabel': 'رمز الوصول للخادم',
      'connectionSave': 'حفظ الاتصال',
      'connectionInvalid':
          'أدخل عنوان HTTPS ورمز وصول صالحًا. يُسمح بـHTTP على localhost للتطوير فقط.',
      'connectionSaved': 'تم حفظ اتصال الخادم بأمان على هذا الجهاز.',
      'connectionRequired': 'اتصل بالخادم المباشر قبل طلب التحليل.',
      'disconnect': 'قطع الاتصال',
      'disconnected': 'تم قطع اتصال الخادم المباشر.',
      'refreshQuota': 'تحديث الرصيد المباشر',
      'cancel': 'إلغاء',
      'resultTitle': 'ملخص تعليمي موحّد',
      'sharedTitle': 'ما ذكره النموذجان',
      'differencesTitle': 'مواضع اختلاف القراءتين',
      'limitsTitle': 'ما لا يمكن تقييمه هنا',
      'noShared': 'لم يُعثر على صياغة متطابقة لملاحظة في القراءتين.',
      'noDifferences':
          'لم يُرصد اختلاف في الصياغة. الاتفاق لا يثبت صحة النتيجة.',
      'noLimitations':
          'لم يذكر النموذجان قيدًا محددًا. تظل جودة الصورة والسياق السريري مهمين.',
      'modelA': 'النموذج أ',
      'modelB': 'النموذج ب',
      'originalTitle': 'القراءتان الأصليتان للنموذجين',
      'openOriginal': 'اعرض القراءتين الأصليتين',
      'closeOriginal': 'أخفِ القراءتين الأصليتين',
      'referenceTitle': 'المرجع التعليمي',
      'referenceReveal': 'اكشف المرجع التعليمي',
      'referenceHide': 'أخفِ المرجع التعليمي',
      'referenceComparison': 'قارن مع كل قراءة',
      'referenceTeachingOnly':
          'إجابة تعليمية مكتوبة لهذه الحالة الاصطناعية؛ وليست تقرير أشعة حقيقيًا.',
      'referenceNeverSent': 'لم يُرسل هذا المرجع إلى أي من النموذجين.',
      'referenceModelA': 'مقارنة بالنموذج أ',
      'referenceModelB': 'مقارنة بالنموذج ب',
      'referenceCombined': 'مقارنة بالملخص الموحّد',
      'demoResultBadge': 'إجابات تجريبية محفوظة',
      'liveResultBadge': 'نتيجة نماذج مباشرة',
      'partialTitle': 'المقارنة غير مكتملة',
      'partialBody':
          'أعاد {model} قراءة واحدة فقط. لم يستجب النموذج الآخر، لذلك لم يُنتج استنتاج موحّد.',
      'partialQuota': 'استهلكت هذه المحاولة مقارنة مباشرة واحدة من رصيد اليوم.',
      'certaintyPossible': 'محتمل',
      'certaintyLikely': 'مرجّح',
      'certaintyHigh': 'ثقة عالية بحسب النموذج',
      'certaintyUnclear': 'غير محسوم',
      'disclaimer':
          'أداة تعليمية فقط، وليست تشخيصًا أو توصية علاجية. وصف النموذج للنتيجة بأنها «مرجّحة» أو «بثقة عالية» لا يعني تأكيدًا سريريًا.',
      'privacyWarning':
          'يرسل الوضع المباشر الصورة المحددة إلى مزوّدي النماذج المضبوطين. استخدم صورًا تعليمية مرخّصة وأزل الأسماء والتواريخ وأي معرّفات. لا ترفع صور مرضى يمكن التعرّف عليهم.',
      'clear': 'مسح النتيجة',
      'referenceLabel': 'المرجع',
      'gainShared':
          'وُصفت محاذاة مفصل الكاحل واستقامته العامة بأنهما محفوظتان.',
      'gainA1':
          'ذُكرت قطعة صغيرة قرب الكعب الوحشي كقطعة قلع محتملة؛ وعمرها غير محسوم.',
      'gainB1':
          'ذُكر امتلاء بسيط في الأنسجة الرخوة الوحشية؛ لم يُحدّد كسر حاد، لكن لم تُستبعد قطعة دقيقة.',
      'gainALimit':
          'لا يمكن تحديد ما إذا كانت القطعة الصغيرة قديمة أم حادة من هذه اللقطة وحدها.',
      'gainBLimit':
          'لا يمكن تقييم إصابة الأربطة أو سبب امتلاء الأنسجة الرخوة بهذه الصورة.',
      'gainReference':
          'المفتاح التعليمي: تتضمن الصورة الاصطناعية قطعة صغيرة أسفل الكعب الوحشي. يعاملها المفتاح كقطعة شبيهة بالقلع غير محسومة ولا يصفها بأنها حادة.',
      'gainCompare':
          'أشار النموذج أ إلى القطعة؛ ولم يسمّها النموذج ب كسرًا حادًا لكنه أبقى الاحتمال قائمًا. يُظهر الجمع هذا الالتباس بدل تحويل أي من العبارتين إلى تشخيص مؤكد.',
      'missShared':
          'تصف القراءتان المحفوظتان محاذاة الكاحل بأنها محفوظة ولا تذكران كسرًا حادًا.',
      'missA1': 'لم يُحدّد كسر حاد.',
      'missB1': 'لم يُحدّد كسر حاد أو خلع.',
      'missALimit':
          'لم تُناقش العلامة القشرية الدقيقة في الجزء السفلي من الشظية.',
      'missBLimit':
          'لم تُناقش العلامة القشرية الدقيقة في الجزء السفلي من الشظية.',
      'missReference':
          'المفتاح التعليمي: يحتوي هذا المثال الاصطناعي على انقطاع قشري رفيع في الجزء السفلي من الشظية، ويمثل كسرًا غير مزاح. تفوت القراءتان المحفوظتان هذه العلامة.',
      'missCompare':
          'هذا اتفاق مقصود لكنه غير صحيح: تفوت القراءتان المحفوظتان العلامة التعليمية الدقيقة نفسها. يوضّح المرجع أن الاتفاق وحده لا يثبت أن الصورة طبيعية.',
      'uploadImage': 'ارفع صورة',
      'demoCaseReady': 'المثال جاهز',
      'noResult': 'ابدأ المقارنة لتظهر القراءات هنا.',
      'modelError':
          'تعذّر إكمال المقارنة المباشرة. تحقق من اتصال الخادم وحاول مرة أخرى.',
      'todayQuota': 'الحد اليومي المباشر: استُخدم {used} من {limit}',
      'demoQuestionLocked':
          'الإجابات التجريبية المحفوظة تخص السؤال التعليمي الظاهر هنا.',
    },
  };
}
