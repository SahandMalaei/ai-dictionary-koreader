local DictionaryLabels = {}

local ENGLISH = { "Definition", "Example", "Synonyms", "Paraphrase", "Etymology" }

local BY_CODE = {
  en = ENGLISH,
  es = { "Definición", "Ejemplo", "Sinónimos", "Paráfrasis", "Etimología" },
  fr = { "Définition", "Exemple", "Synonymes", "Paraphrase", "Étymologie" },
  de = { "Definition", "Beispiel", "Synonyme", "Umschreibung", "Etymologie" },
  it = { "Definizione", "Esempio", "Sinonimi", "Parafrasi", "Etimologia" },
  pt = { "Definição", "Exemplo", "Sinónimos", "Paráfrase", "Etimologia" },
  ca = { "Definició", "Exemple", "Sinònims", "Parafrasi", "Etimologia" },
  nl = { "Definitie", "Voorbeeld", "Synoniemen", "Parafrase", "Etymologie" },
  pl = { "Definicja", "Przykład", "Synonimy", "Parafraza", "Etymologia" },
  ru = { "Определение", "Пример", "Синонимы", "Парафраз", "Этимология" },
  uk = { "Визначення", "Приклад", "Синоніми", "Парафраз", "Етимологія" },
  zh = { "释义", "例句", "同义词", "改写", "词源" },
  ja = { "定義", "例文", "類義語", "言い換え", "語源" },
  ko = { "정의", "예문", "유의어", "바꿔 말하기", "어원" },
  ar = { "التعريف", "مثال", "مرادفات", "إعادة صياغة", "أصل الكلمة" },
  tr = { "Tanım", "Örnek", "Eş anlamlılar", "Açıklama", "Etimoloji" },
  hu = { "Definíció", "Példa", "Szinonimák", "Parafrázis", "Etimológia" },
  id = { "Definisi", "Contoh", "Sinonim", "Parafrasa", "Etimologi" },
}

local CODE_BY_NAME = {
  english = "en", en = "en", ["en-us"] = "en", ["en-gb"] = "en",
  spanish = "es", espanol = "es", ["español"] = "es", es = "es",
  french = "fr", francais = "fr", ["français"] = "fr", fr = "fr",
  german = "de", deutsch = "de", de = "de",
  italian = "it", italiano = "it", it = "it",
  portuguese = "pt", portugues = "pt", ["português"] = "pt", pt = "pt",
  catalan = "ca", catala = "ca", ["català"] = "ca", ca = "ca",
  dutch = "nl", nederlands = "nl", nl = "nl",
  polish = "pl", polski = "pl", pl = "pl",
  russian = "ru", ru = "ru",
  ukrainian = "uk", uk = "uk",
  chinese = "zh", zh = "zh",
  japanese = "ja", ja = "ja",
  korean = "ko", ko = "ko",
  arabic = "ar", ar = "ar",
  turkish = "tr", tr = "tr",
  hungarian = "hu", hu = "hu",
  indonesian = "id", id = "id",
}

function DictionaryLabels.code_from_output_language(name)
  return CODE_BY_NAME[tostring(name or ""):lower()] or "en"
end

function DictionaryLabels.code_for_answers()
  local ok_prompt, prompt = pcall(require, "prompt_i18n")
  if ok_prompt and type(prompt.language) == "function" and prompt.language() ~= "en" then
    return prompt.language()
  end
  local ok_config, config = pcall(require, "configuration_manager")
  if ok_config and type(config.get_output_language) == "function" then
    return DictionaryLabels.code_from_output_language(config.get_output_language())
  end
  return "en"
end

function DictionaryLabels.for_code(code)
  return BY_CODE[code] or ENGLISH
end

function DictionaryLabels.parse_list(code)
  local seen = {}
  local result = {}
  local function add(list)
    for index, label in ipairs(list) do
      if type(label) == "string" and label ~= "" and not seen[label] then
        seen[label] = true
        result[#result + 1] = label
      end
    end
  end
  add(DictionaryLabels.for_code(code))
  add(ENGLISH)
  return result
end

return DictionaryLabels
