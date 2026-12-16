# Languages and countries

## Languages

en, tr, es, de, fr, pt (Brazilian, code `pt`), it, ja, ko, zh-Hant, pl, nl,
ar, he, id, vi, th, sv, da, nb, cs, ro, uk, hu, zh-Hans, ru, ca, hr, sk, el,
fi, hi, ms; everything beyond en/tr is machine-translated, no native review.
ar and he are right to left. The App Store also gets regional
listings that reuse an app language's screenshots: en-GB, en-AU, en-CA, es-MX,
fr-CA, pt-PT (Apple indexes a second locale's keywords in some countries,
es-MX in the US). Store-only App Store locales the app is not translated
into: bn-BD, gu-IN, kn-IN, ml-IN, mr-IN, or-IN, pa-IN, ta-IN, te-IN, ur-PK,
sl-SI; their descriptions say the app is in English (and Hindi), with the
English screenshots, and Play has none of them. Chinese is two languages by script. Simplified is code
`zh-Hans` and runs as locale `zh_Hans` (`app_zh_Hans.arb`); Traditional is
code `zh-Hant` and runs as `zh_TW` (`app_zh.arb` holds its text, gen_l10n
requires it beside the empty `app_zh_TW.arb`), so dates and Material's texts
are Traditional. The code is what settings, `l10n.<code>`, the generator's
`lang` and topic `announcements_<code>` use. A Chinese phone gets its
script, else its region's: TW, HK and MO Traditional, any other Simplified
(`resolvePhoneLocale`, which `MaterialApp` resolves with too). UI strings via
`gen_l10n` ARB files; exercise and program text per language (`l10n.<code>`),
missing falls back to English. Generator texts live in the rules: new texts go
into the seed and, on a project that already has rules, are published as its
next version on top of that project's own rules (the import leaves published
rules to the panel). The app follows the phone's language (unsupported gives
English); Profile › Appearance › Language overrides it.
- Every language: exercise names, training terms, split terms and day names
  stay English; set marks W and D stay; muscles follow that language's gym
  usage; aliases add local search names after the English ones. Address: tr
  sen, es tú (neutral), de du, fr tu, pt você, it tu, ja です/ます, ko 해요체,
  zh-Hant 你 (Taiwan usage), zh-Hans 你 (mainland usage), pl ty, nl je, ar neutral wording, else the
  masculine singular, he the infinitive for instructions, else the masculine
  singular, id kamu, vi bạn, th คุณ without gendered particles, sv/da/nb du,
  cs ty, ro tu, uk ти, hu te, ru ты, ca tu, hr ti, sk ty, el εσύ, fi sinä,
  hi आप (everyday Hindi with common English loanwords, Latin digits), ms
  anda.
- Turkish: exercise texts Turkish; program/split names keep the English split
  term ("Upper/Lower 4 Gün"); day names as stored; muscles in gym usage
  (biceps "Ön kol", lats "Sırt"; body measurements keep "Ön kol" for the
  forearm); English terms: set, superset, drop set, circuit, RIR, RPE, 1RM,
  Squat/Hinge/Lunge as patterns (the terms are in the ARB files).
- Privacy policy and terms stay English in every language (the KVKK text is
  Turkish). Announcements use one topic per language, so the panel must send a
  version per language.

## Countries

Every App Store territory but mainland China (ICP filing, Google services
blocked), new ones automatically, from 1.1.0's release on; Google Play the
same at its production release. A country without a listing in its language
shows the English one. The EU ones need Apple's trader status (EU DSA), whose
address, phone and email are public on the App Store.
