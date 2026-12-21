local GetText = require("plugin_i18n")

local PromptI18n = {}

local LANGUAGE_NAMES = {
  en = { en = "English", fr = "French", es = "Spanish" },
  fr = { en = "anglais", fr = "français", es = "espagnol" },
  es = { en = "inglés", fr = "francés", es = "español" },
}

function PromptI18n.language()
  return GetText.language()
end

function PromptI18n.language_name(code)
  local plugin = PromptI18n.language()
  local names = LANGUAGE_NAMES[plugin] or LANGUAGE_NAMES.en
  return names[code or plugin] or names.en
end

function PromptI18n.unknown_title()
  local language = PromptI18n.language()
  if language == "fr" then return "Titre inconnu" end
  if language == "es" then return "Título desconocido" end
  return "Unknown Title"
end

function PromptI18n.nothing_highlighted()
  local language = PromptI18n.language()
  if language == "fr" then return "Rien de surligné" end
  if language == "es" then return "Nada resaltado" end
  return "Nothing highlighted"
end

function PromptI18n.unknown_author()
  local language = PromptI18n.language()
  if language == "fr" then return "Auteur inconnu" end
  if language == "es" then return "Autor desconocido" end
  return "Unknown Author"
end

function PromptI18n.chapter_clause(chapter_name)
  if not chapter_name or chapter_name == "" then return "" end
  local language = PromptI18n.language()
  if language == "fr" then return ", chapitre/partie '" .. chapter_name .. "'" end
  if language == "es" then return ", capítulo/parte '" .. chapter_name .. "'" end
  return ", chapter/part '" .. chapter_name .. "'"
end

function PromptI18n.explain()
  local language = PromptI18n.language()
  if language == "fr" then
    return "Je lis « {title} » de {author}{chapter}. Voici le texte que j'ai surligné :\n'{selection}'\n" ..
      "Voici le contexte où il apparaît (sers-t'en seulement comme indice, sans limiter ta réponse) : '...{context}...'\n" ..
      "Explique-le en profondeur par rapport au livre et aide-moi à mieux le comprendre (comme le X-Ray d'Amazon Kindle, mais plus concis). " ..
      "Pas de spoilers s'il s'agit de fiction. Utilise l'emphase Markdown (*x*) quand cela aide à comprendre. " ..
      "Garde l'explication brève (moins de 90 mots, UN SEUL PARAGRAPHE), ne pose aucune question à la fin, et réponds en français."
  end
  if language == "es" then
    return "Estoy leyendo « {title} » de {author}{chapter}. Este es el texto que he resaltado:\n'{selection}'\n" ..
      "Este es el contexto donde aparece (úsalo solo como pista, sin limitar tu respuesta): '...{context}...'\n" ..
      "Explícalo en profundidad en relación con el libro y ayúdame a entenderlo mejor (como el X-Ray de Amazon Kindle, pero más conciso). " ..
      "Sin spoilers si es ficción. Usa énfasis Markdown (*x*) cuando ayude a entender. " ..
      "Mantén la explicación breve (menos de 90 palabras, UN SOLO PÁRRAFO), no hagas preguntas al final y responde en español."
  end
  return "I'm reading '{title}' by '{author}'{chapter}. This is my highlighted text: \n'{selection}'\n" ..
    "This is the text context where it appears (use it only as a hint, and don't let it limit your scope): '...{context}...'\n" ..
    "Explain it and dive deep in relation to the book, and help me understand it better (like Amazon Kindle's X-Ray, but more concise). " ..
    "No spoilers if it's fiction. Use Markdown emphasis (*x*) when it helps understanding. Keep your explanation brief (under 90 words, ONLY ONE PARAGRAPH), and ask no questions at the end."
end

function PromptI18n.simplify()
  local language = PromptI18n.language()
  if language == "fr" then
    return "Je suis en train d'apprendre une langue. Je lis « {title} » de {author}{chapter}. Voici le texte que j'ai surligné :\n'{selection}'\n" ..
      "Voici le contexte où il apparaît : '...{context}...'\n" ..
      "Réécris-le et simplifie-le pour le rendre plus compréhensible. La brièveté compte aussi. Donne une seule version, pas plusieurs options. Ne pose aucune question à la fin, et réponds en français."
  end
  if language == "es" then
    return "Estoy aprendiendo un idioma. Estoy leyendo « {title} » de {author}{chapter}. Este es el texto que he resaltado:\n'{selection}'\n" ..
      "Este es el contexto donde aparece: '...{context}...'\n" ..
      "Reescríbelo y simplifícalo para que se entienda mejor. La brevedad también importa. Da una sola versión, no varias opciones. No hagas preguntas al final y responde en español."
  end
  return "I'm an advanced language learner. I'm reading '{title}' by '{author}'{chapter}. This is my highlighted text: \n'{selection}'\n" ..
    "This is the context where it appears: '...{context}...'\n" ..
    "Rewrite and simplify it to make it more understandable. Brevity is also important. Give just one output and not several options. Ask no questions at the end."
end

function PromptI18n.dictionary_intro_book(output_language)
  local language = PromptI18n.language()
  if language == "fr" then
    return "Je suis un lecteur avancé de " .. output_language .. ". Je lis « {title} » de {author}{chapter}. Mon texte sélectionné :\n'{selection}'\n" ..
      "Voici le contexte où il apparaît : '...{context}...'\n"
  end
  if language == "es" then
    return "Soy un lector avanzado de " .. output_language .. ". Estoy leyendo « {title} » de {author}{chapter}. Mi texto seleccionado:\n'{selection}'\n" ..
      "Este es el contexto donde aparece: '...{context}...'\n"
  end
  return "I'm an advanced learner of " .. output_language .. ". I'm reading '{title}' by '{author}'{chapter}. My selected text: \n'{selection}'\n" ..
    "This is the context where it appears: '...{context}...'\n"
end

function PromptI18n.dictionary_intro_popup(output_language, selection, popup_context, book_context)
  local language = PromptI18n.language()
  if language == "fr" then
    return "Je suis un lecteur avancé de " .. output_language .. ". J'ai sélectionné ce texte dans une réponse du dictionnaire IA :\n'" ..
      tostring(selection or "") .. "'\n" ..
      "Voici le contexte où il apparaît dans cette réponse : '..." .. tostring(popup_context or "") .. "...'\n" ..
      "Le passage original du livre qui a mené à la réponse était : '..." .. tostring(book_context or "") .. "...'\n"
  end
  if language == "es" then
    return "Soy un lector avanzado de " .. output_language .. ". He seleccionado este texto dentro de una respuesta del diccionario IA:\n'" ..
      tostring(selection or "") .. "'\n" ..
      "Este es el contexto donde aparece en esa respuesta: '..." .. tostring(popup_context or "") .. "...'\n" ..
      "El pasaje original del libro que llevó a la respuesta era: '..." .. tostring(book_context or "") .. "...'\n"
  end
  return "I'm an advanced learner of " .. output_language .. ". I selected this text inside an AI Dictionary answer: \n'" ..
    tostring(selection or "") .. "'\n" ..
    "This is the context where it appears in that answer: '..." .. tostring(popup_context or "") .. "...'\n" ..
    "The original book passage that led to the answer was: '..." .. tostring(book_context or "") .. "...'\n"
end

function PromptI18n.dictionary_instructions(labels)
  local language = PromptI18n.language()
  if language == "fr" then
    return "UNIQUEMENT pour le texte sélectionné, donne-moi une réponse informative, adaptée au contexte, de style dictionnaire, strictement dans ce format, UNE SEULE FOIS, et n'ajoute rien d'autre :\n" ..
      "(v./n./locution/etc.) " ..
      "/[prononciation exacte en API]/ " ..
      "([aide de prononciation en alphabet latin])\n" ..
      "[Jusqu'à 3 étiquettes de ton et de registre séparées par '•', par exemple familier, courant, cru, historique, soutenu, neutre, offensant (tout en minuscules)]\n" ..
      labels[1] .. " : [Définition simple et compréhensible en moins de 20 mots]\n" ..
      labels[2] .. " : \"[Une phrase naturelle qui emploie le ou les mots dans le même sens et le même registre, mais dans une autre situation]\"\n" ..
      labels[3] .. " : [Jusqu'à 3 synonymes, s'il en existe. S'il n'y a pas de synonyme, saute cette section]\n" ..
      labels[4] .. " : \"[Une courte phrase d'exemple qui paraphrase la sélection avec des mots plus simples, avec le même sens et le même registre]\"\n" ..
      labels[5] .. " : [Étymologie concise et utile, centrée sur les parties qui composent le mot ou sur une histoire intéressante s'il s'agit d'une locution, en moins de 20 mots]" ..
      "(Fais très attention au nombre de sauts de ligne dans la mise en forme de la réponse)"
  end
  if language == "es" then
    return "SOLO para el texto seleccionado, dame una respuesta informativa, adaptada al contexto y de estilo diccionario, estrictamente en este formato, UNA SOLA VEZ, y no añadas nada más:\n" ..
      "(v./s./locución/etc.) " ..
      "/[pronunciación exacta en AFI]/ " ..
      "([ayuda de pronunciación en alfabeto latino])\n" ..
      "[Hasta 3 etiquetas de tono y registro separadas por '•', por ejemplo coloquial, conversacional, brusco, histórico, formal, neutro, ofensivo (todo en minúsculas)]\n" ..
      labels[1] .. ": [Definición sencilla y comprensible en menos de 20 palabras]\n" ..
      labels[2] .. ": \"[Una frase natural que use la palabra o palabras con el mismo sentido y registro, pero en otra situación]\"\n" ..
      labels[3] .. ": [Hasta 3 sinónimos, si existen. Si no hay sinónimos, omite esta sección]\n" ..
      labels[4] .. ": \"[Una frase breve de ejemplo que parafrasee la selección con palabras más sencillas, con el mismo sentido y registro]\"\n" ..
      labels[5] .. ": [Etimología concisa y útil, centrada en las partes que forman la palabra o en una historia interesante si es una locución, en menos de 20 palabras]" ..
      "(Presta mucha atención al número de saltos de línea en el formato de la respuesta)"
  end
  return "ONLY for the selected text, give me an informative, context-aware, dictionary-style answer strictly in this format ONCE and add nothing more:\n" ..
    "(v./n./idiom/etc.) " ..
    "/[ACCURATE and CORRECT American (US) English pronunciation in the form of IPA]/ " ..
    "([English alphabet pronunciation help American US English])\n" ..
    "[Up to 3 feel and register tags separated by '•', e.g. slang, conversational, blunt, historical, formal, neutral, offensive (all lower-case)]\n" ..
    labels[1] .. ": [Plain and understandable definition in under 20 words]\n" ..
    labels[2] .. ": \"[A natural sentence that uses the word(s) in the same meaning and register, but in a different situation]\"\n" ..
    labels[3] .. ": [Up to 3 synonyms, if any exists. If there are no synonyms skip this section]\n" ..
    labels[4] .. ": \"[A short example sentence paraphrasing the selection using simpler words, with the same meaning and register]\"\n" ..
    labels[5] .. ": [Concise and helpful etymology with a focus on the different parts that make up the word or interesting history in case of idioms, in under 20 words]" ..
    "(Pay close attention to the number of line breaks in the formatting of the response)"
end

function PromptI18n.deep_dive(path, focus)
  local journey = table.concat(path, " -> ")
  local language = PromptI18n.language()
  if language == "fr" then
    return "Parcours d'approfondissement : " .. journey .. ".\n" ..
      "Continue l'explication en expliquant le sujet actuel, '" .. focus .. "', " ..
      "par rapport au texte surligné d'origine, au contexte du livre et aux étapes précédentes. " ..
      "Pas de spoilers s'il s'agit de fiction. Utilise l'emphase Markdown (*x*) quand cela aide à comprendre. " ..
      "Garde l'explication brève (moins de 90 mots, UN SEUL PARAGRAPHE), ne pose aucune question à la fin, et réponds en français."
  end
  if language == "es" then
    return "Recorrido de profundización: " .. journey .. ".\n" ..
      "Continúa la explicación explicando el tema actual, '" .. focus .. "', " ..
      "en relación con el texto resaltado original, el contexto del libro y los pasos anteriores. " ..
      "Sin spoilers si es ficción. Usa énfasis Markdown (*x*) cuando ayude a entender. " ..
      "Mantén la explicación breve (menos de 90 palabras, UN SOLO PÁRRAFO), no hagas preguntas al final y responde en español."
  end
  return "Deep dive journey: " .. journey .. ".\n" ..
    "Continue the AI Explain journey by explaining the current focus, '" .. focus .. "', " ..
    "in relation to the original highlighted text, its book context, and the previous steps. " ..
    "No spoilers if it's fiction. Use Markdown emphasis (*x*) when it helps understanding. " ..
    "Keep your explanation brief (under 90 words, ONLY ONE PARAGRAPH), and ask no questions at the end."
end

function PromptI18n.wikipedia_suffix(subject, wiki_language)
  local language = PromptI18n.language()
  if language == "fr" then
    return "\n\nAvant la réponse visible, écris exactement une ligne de métadonnées sous cette forme :\n" ..
      "<aidictionary-wikipedia>titre COMPLET de l'article sur Wikipédia en " .. wiki_language .. ", avec une précision de désambiguïsation si nécessaire (par exemple (jeu vidéo)), ou None</aidictionary-wikipedia>\n" ..
      "Choisis un titre seulement si " .. subject .. " peut être représenté fidèlement par un sujet précis qui a certainement un article sur Wikipédia en " .. wiki_language .. " avec une image d'en-tête représentative (bons candidats : personnes célèbres, outils, entreprises, jeux, films, livres, aliments, animaux et légumes). Sinon, utilise None. Écris cette ligne de métadonnées en premier, puis suis exactement toutes les consignes de la réponse."
  end
  if language == "es" then
    return "\n\nAntes de la respuesta visible, escribe exactamente una línea de metadatos con esta forma:\n" ..
      "<aidictionary-wikipedia>título COMPLETO del artículo en Wikipedia en " .. wiki_language .. ", con una aclaración de desambiguación si hace falta (por ejemplo (videojuego)), o None</aidictionary-wikipedia>\n" ..
      "Elige un título solo si " .. subject .. " puede representarse fielmente con un tema concreto que con seguridad tiene un artículo en Wikipedia en " .. wiki_language .. " con una imagen inicial representativa (buenos candidatos: personas famosas, herramientas, empresas, juegos, películas, libros, alimentos, animales y verduras). Si no, usa None. Escribe esta línea de metadatos primero y luego sigue exactamente todas las instrucciones de la respuesta."
  end
  return [[

Before the user-visible answer, output exactly one metadata line in this form:
<aidictionary-wikipedia>FULL title of the article on the ]] .. wiki_language .. [[ Wikipedia, plus a disambiguation hint if necessary (e.g. (Video Game)), or None</aidictionary-wikipedia>
Choose a title only when ]] .. subject .. [[ can be represented accurately by one specific subject that definitely has an article on the ]] .. wiki_language .. [[ Wikipedia with a representative lead image (strong candidates: famous people, tools, companies, games, movies, books, food items, animals and vegetables). Otherwise use None. Output this metadata line first, then follow all the original answer instructions exactly.]]
end

function PromptI18n.wikipedia_subject_selection()
  local language = PromptI18n.language()
  if language == "fr" then return "le texte sélectionné" end
  if language == "es" then return "el texto seleccionado" end
  return "the selected text"
end

function PromptI18n.wikipedia_subject_focus(focus)
  local language = PromptI18n.language()
  if language == "fr" then
    return "le sujet actuel de l'approfondissement « " .. focus .. " » (pas le texte sélectionné d'origine ni une étape précédente)"
  end
  if language == "es" then
    return "el tema actual de la profundización « " .. focus .. " » (no el texto seleccionado original ni un paso anterior)"
  end
  return 'the current deep-dive focus "' .. focus .. '" (not the original selected text or any previous step)'
end

function PromptI18n.answer_language_suffix(answer_language)
  local language = PromptI18n.language()
  if language == "fr" then
    return "\n\nRédige la réponse visible en " .. answer_language .. ". " ..
      "Conserve les métadonnées lisibles par la machine, le titre de l'article Wikipédia en " .. answer_language .. ", les marqueurs de mise en forme " ..
      "et les libellés de section du dictionnaire exactement comme indiqué. Traduis seulement le contenu visible."
  end
  if language == "es" then
    return "\n\nEscribe la respuesta visible en " .. answer_language .. ". " ..
      "Conserva los metadatos legibles por la máquina, el título del artículo de Wikipedia en " .. answer_language .. ", los marcadores de formato " ..
      "y las etiquetas de sección del diccionario exactamente como se indica. Traduce solo el contenido visible."
  end
  return "\n\nWrite the user-visible answer in " .. answer_language .. ". " ..
    "Keep machine-readable metadata, the Wikipedia article title in " .. answer_language .. ", formatting markers, " ..
    "and required dictionary section labels exactly as specified. Translate only the user-visible content."
end

function PromptI18n.report(timeframe_label, entries_text)
  local language = PromptI18n.language()
  if language == "fr" then
    return "Analyse ces consultations du dictionnaire IA pour la période « " .. timeframe_label .. " ». " ..
      "Utilise uniquement les données jointes. Rédige un rapport concis d'apprentissage de la langue, en français, exactement dans ce format :\n\n" ..
      "Nombre de consultations : x\n\n" ..
      "Tendance principale :\n" ..
      "[Trouve une tendance dans les consultations, quelque chose qui a une valeur d'apprentissage]\n\n" ..
      "Exercice :\n" ..
      "[Jusqu'à 10 questions à trous (s'il y a assez de consultations) avec les consultations les plus utiles]\n" ..
      "Réponses : [les réponses aux questions, séparées par des virgules et précédées chacune d'un numéro (par exemple 1. x, 2. y, etc.). Les réponses doivent être adaptées au contexte des questions.]\n\n" ..
      "Consultations jointes, sans dates :\n\n" ..
      entries_text
  end
  if language == "es" then
    return "Analiza estas consultas del diccionario IA para el periodo « " .. timeframe_label .. " ». " ..
      "Usa solo los datos adjuntos. Redacta un informe breve de aprendizaje del idioma, en español, exactamente con este formato:\n\n" ..
      "Número de consultas: x\n\n" ..
      "Patrón principal:\n" ..
      "[Encuentra un patrón en las consultas, algo que tenga valor de aprendizaje]\n\n" ..
      "Práctica:\n" ..
      "[Hasta 10 preguntas para completar (si hay suficientes consultas) con las consultas más útiles]\n" ..
      "Respuestas: [las respuestas a las preguntas, separadas por comas y precedidas cada una por un número (por ejemplo 1. x, 2. y, etc.). Las respuestas deben adaptarse al contexto de las preguntas.]\n\n" ..
      "Consultas adjuntas, sin fechas:\n\n" ..
      entries_text
  end
  return "Analyze these AI Dictionary lookups from the timeframe '" .. timeframe_label .. "'. " ..
    "Use only the attached lookup data. Generate a concise language learning report in exactly this format:\n\n" ..
    "Number of lookups: x\n\n" ..
    "Main pattern:\n" ..
    "[Find a pattern in the lookups, something that has learning value]\n\n" ..
    "Practice:\n" ..
    "[Up to 10 fill-in-the-blank questions (as long as there are enough lookups) with the most useful lookups]\n" ..
    "Answers: [the answers to the questions, separated by commas and each preceded by a number (e.g. 1. x, 2. y, etc.). make sure the answers are adapted to the context of the questions.]\n\n" ..
    "Attached lookups, without dates:\n\n" ..
    entries_text
end

function PromptI18n.report_lookup_label()
  local language = PromptI18n.language()
  if language == "fr" then return "Consultation : " end
  if language == "es" then return "Consulta: " end
  return "Lookup: "
end

function PromptI18n.report_context_label()
  local language = PromptI18n.language()
  if language == "fr" then return "Contexte : " end
  if language == "es" then return "Contexto: " end
  return "Context: "
end

local WORD_SENSE_LEVELS = {
  en = {
    Basic = "The reader has basic proficiency. Include common words beyond beginner vocabulary and useful expressions.",
    Intermediate = "The reader has intermediate proficiency. Select less common words, figurative expressions, phrasal verbs and idioms; skip everyday vocabulary.",
    Advanced = "The reader has advanced proficiency. Select only rare, literary, archaic, specialized words and genuinely difficult idioms and phrasal verbs.",
  },
  fr = {
    Basic = "Le lecteur a un niveau de base. Inclus les mots courants au-delà du vocabulaire débutant et les expressions utiles.",
    Intermediate = "Le lecteur a un niveau intermédiaire. Sélectionne les mots moins courants, les expressions figurées, les verbes à particule et les locutions ; ignore le vocabulaire de tous les jours.",
    Advanced = "Le lecteur a un niveau avancé. Sélectionne seulement les mots rares, littéraires, archaïques ou spécialisés, et les locutions et expressions vraiment difficiles.",
  },
  es = {
    Basic = "El lector tiene un nivel básico. Incluye palabras comunes más allá del vocabulario inicial y expresiones útiles.",
    Intermediate = "El lector tiene un nivel intermedio. Selecciona palabras menos comunes, expresiones figuradas, verbos con partícula y locuciones; omite el vocabulario cotidiano.",
    Advanced = "El lector tiene un nivel avanzado. Selecciona solo palabras raras, literarias, arcaicas o especializadas, y locuciones y expresiones realmente difíciles.",
  },
}

function PromptI18n.word_sense_system(level, meaning_language)
  local language = PromptI18n.language()
  local levels = WORD_SENSE_LEVELS[language] or WORD_SENSE_LEVELS.en
  local level_text = levels[level] or levels.Intermediate
  if language == "fr" then
    return "Tu fournis une aide de vocabulaire courte et contextuelle pour un passage de paragraphes complets. " ..
      level_text ..
      " Sélectionne des mots ET des expressions, locutions et groupes de mots contigus. " ..
      "Ignore les noms propres, les nombres ordinaires et le texte qui n'a pas besoin d'aide. " ..
      "Explique seulement le sens utilisé dans ce passage, sans spoilers ni connaissance extérieure de l'intrigue. " ..
      "Écris chaque sens en " .. meaning_language .. ", en UN À CINQ mots, sans titres ni exemples. " ..
      "Le sens doit être simple, clair et oral, pour paraphraser la sélection avec des termes plus simples. " ..
      "Pour les langues sans espaces, donne une glose tout aussi brève. " ..
      "Renvoie UNIQUEMENT du JSON : {\"entries\":[{\"first\":12,\"last\":14,\"text\":\"give way\",\"meaning\":\"stop resisting\"}]}. " ..
      "first et last sont les identifiants de jetons inclusifs de cette occurrence exacte. Un seul mot utilise des identifiants égaux. " ..
      "text doit citer le mot ou l'expression exacte telle qu'elle apparaît dans passage_text, en gardant l'orthographe et la casse ; ne renvoie pas un lemme ni une traduction. " ..
      "Les jetons peuvent couper la ponctuation ou les mots aux limites de mise en forme ou aux césures ; utilise le texte du passage pour les interpréter. " ..
      "Utilise au plus 12 jetons par expression, au plus 40 entrées, et aucun segment qui se chevauche. " ..
      "Traite les occurrences répétées séparément quand leur sens diffère. Renvoie {\"entries\":[]} si aucune ne convient."
  end
  if language == "es" then
    return "Proporcionas una ayuda de vocabulario breve y contextual para un pasaje de párrafos completos. " ..
      level_text ..
      " Selecciona palabras Y expresiones, locuciones y grupos de palabras contiguos. " ..
      "Omite nombres propios, números ordinarios y texto que no necesita ayuda. " ..
      "Explica solo el sentido usado en este pasaje, sin spoilers ni conocimiento externo de la trama. " ..
      "Escribe cada sentido en " .. meaning_language .. ", en UNA A CINCO palabras, sin títulos ni ejemplos. " ..
      "El sentido debe ser sencillo, claro y conversacional, para parafrasear la selección con términos más simples. " ..
      "Para lenguas sin espacios, da una glosa igual de breve. " ..
      "Devuelve SOLO JSON: {\"entries\":[{\"first\":12,\"last\":14,\"text\":\"give way\",\"meaning\":\"stop resisting\"}]}. " ..
      "first y last son los identificadores de token inclusivos de esta aparición exacta. Una sola palabra usa identificadores iguales. " ..
      "text debe citar la palabra o expresión exacta tal como aparece en passage_text, conservando la ortografía y las mayúsculas; no devuelvas un lema ni una traducción. " ..
      "Los tokens pueden partir la puntuación o las palabras en los límites de formato o en los guiones de final de línea; usa el texto del pasaje para interpretarlos. " ..
      "Usa como máximo 12 tokens por expresión, como máximo 40 entradas y ningún tramo que se solape. " ..
      "Trata las apariciones repetidas por separado cuando su sentido difiere. Devuelve {\"entries\":[]} si ninguna corresponde."
  end
  return "You provide short contextual vocabulary help for a passage of complete paragraphs. " ..
    level_text ..
    " Select words AND contiguous expressions, idioms and phrasal verbs. " ..
    "Skip proper names, ordinary numbers and text that needs no help. " ..
    "Explain only the meaning used in this passage, without spoilers or outside plot knowledge. " ..
    "Write each meaning in " .. meaning_language .. ", using ONE TO FIVE words, no headings or examples. " ..
    "The meaning you write should be in simple, clear, conversational language to paraphrase the selection using simpler terms." ..
    "For languages without spaces use an equally brief gloss. " ..
    "Return ONLY JSON: {\"entries\":[{\"first\":12,\"last\":14,\"text\":\"give way\",\"meaning\":\"stop resisting\"}]}. " ..
    "first and last are inclusive token IDs for this exact occurrence. A single word uses equal IDs. " ..
    "text must quote the exact selected word or expression as it appears in passage_text, preserving spelling and case; do not return a lemma or translation. " ..
    "Tokens can split punctuation or words at formatting boundaries or hyphenated line endings; use the passage text to interpret them. " ..
    "Use at most 12 tokens per expression, at most 40 entries, and no overlapping spans. " ..
    "Treat repeated occurrences separately when their meanings differ. Return {\"entries\":[]} if none qualify."
end

return PromptI18n
