local _, ns = ...

-- Order of the language menu. Codes are what `/ravenwatch lang <code>` takes.
ns.LANGS = { "en", "de", "fr", "es", "pt", "it", "ru", "ko", "zh", "tw", "tr" }
ns.LANG_NAMES = {
  en = "English", de = "Deutsch", fr = "Français", es = "Español", pt = "Português", it = "Italiano",
  ru = "Русский", ko = "한국어", zh = "简体中文", tw = "繁體中文", tr = "Türkçe",
}
local CLIENT = { enUS = "en", enGB = "en", deDE = "de", frFR = "fr", esES = "es", esMX = "es", ptBR = "pt",
  itIT = "it", ruRU = "ru", koKR = "ko", zhCN = "zh", zhTW = "tw" }

local strings = {
  en = {
    TAB_PARTY = "Companions", TAB_CHRONICLE = "Chronicle", YOU = "You", LANGUAGE = "Language",
    SEEN = "seen %s", UPDATED = "last news %s",
    NOW = "just now", MIN = "%d min ago", HOUR = "%d h ago", DAY = "%d d ago",
    AWAY_TITLE = "While you were away", AWAY_NONE = "No news from your companions yet.", AWAY_OPEN = "Open Ravenwatch",
    NO_FRIENDS = "No word from your companions yet. Is Huginn running on their computer and yours?",
    EMPTY_LOG = "Nothing written in the chronicle yet.",
    LEVEL_RANGE = "level %d -> %d", BOSSES = "%d bosses slain", DEATHS = "died %d times", NOW_IN = "now in %s", ILVL = "ilvl %d",
    E_LEVEL = "reached level %d", E_ZONE = "discovered %s", E_BOSS = "defeated %s", E_DEATH = "died in %s",
    E_ITEM = "obtained %s", E_SKILL = "%s reached %d", E_MOUNT = "new mount: %s",
    LANG_SET = "Language: %s",
  },
  de = {
    TAB_PARTY = "Gefährten", TAB_CHRONICLE = "Chronik", YOU = "Du", LANGUAGE = "Sprache",
    SEEN = "gesehen %s", UPDATED = "Neuigkeiten %s",
    NOW = "gerade eben", MIN = "vor %d Min.", HOUR = "vor %d Std.", DAY = "vor %d Tagen",
    AWAY_TITLE = "Während du weg warst", AWAY_NONE = "Noch keine Neuigkeiten von deinen Gefährten.", AWAY_OPEN = "Ravenwatch öffnen",
    NO_FRIENDS = "Noch keine Nachricht von deinen Gefährten. Läuft Huginn auf ihrem und deinem Computer?",
    EMPTY_LOG = "Die Chronik ist noch leer.",
    LEVEL_RANGE = "Stufe %d -> %d", BOSSES = "%d Bosse besiegt", DEATHS = "%d-mal gestorben", NOW_IN = "jetzt in %s", ILVL = "iLvl %d",
    E_LEVEL = "hat Stufe %d erreicht", E_ZONE = "hat %s entdeckt", E_BOSS = "hat %s besiegt", E_DEATH = "ist in %s gestorben",
    E_ITEM = "hat %s erhalten", E_SKILL = "%s auf %d", E_MOUNT = "neues Reittier: %s",
    LANG_SET = "Sprache: %s",
  },
  fr = {
    TAB_PARTY = "Compagnons", TAB_CHRONICLE = "Chronique", YOU = "Vous", LANGUAGE = "Langue",
    SEEN = "vu %s", UPDATED = "dernières nouvelles %s",
    NOW = "à l'instant", MIN = "il y a %d min", HOUR = "il y a %d h", DAY = "il y a %d j",
    AWAY_TITLE = "Pendant votre absence", AWAY_NONE = "Pas encore de nouvelles de vos compagnons.", AWAY_OPEN = "Ouvrir Ravenwatch",
    NO_FRIENDS = "Pas encore de nouvelles de vos compagnons. Huginn tourne-t-il sur leur ordinateur et sur le vôtre ?",
    EMPTY_LOG = "La chronique est encore vide.",
    LEVEL_RANGE = "niveau %d -> %d", BOSSES = "%d boss vaincus", DEATHS = "mort %d fois", NOW_IN = "actuellement : %s", ILVL = "niv. obj. %d",
    E_LEVEL = "a atteint le niveau %d", E_ZONE = "a découvert %s", E_BOSS = "a vaincu %s", E_DEATH = "est mort : %s",
    E_ITEM = "a obtenu %s", E_SKILL = "%s : %d", E_MOUNT = "nouvelle monture : %s",
    LANG_SET = "Langue : %s",
  },
  es = {
    TAB_PARTY = "Compañeros", TAB_CHRONICLE = "Crónica", YOU = "Tú", LANGUAGE = "Idioma",
    SEEN = "visto %s", UPDATED = "últimas noticias %s",
    NOW = "ahora mismo", MIN = "hace %d min", HOUR = "hace %d h", DAY = "hace %d d",
    AWAY_TITLE = "Mientras no estabas", AWAY_NONE = "Aún no hay noticias de tus compañeros.", AWAY_OPEN = "Abrir Ravenwatch",
    NO_FRIENDS = "Aún no hay noticias de tus compañeros. ¿Huginn está funcionando en su ordenador y en el tuyo?",
    EMPTY_LOG = "La crónica aún está vacía.",
    LEVEL_RANGE = "nivel %d -> %d", BOSSES = "%d jefes derrotados", DEATHS = "murió %d veces", NOW_IN = "ahora en %s", ILVL = "nv. obj. %d",
    E_LEVEL = "alcanzó el nivel %d", E_ZONE = "descubrió %s", E_BOSS = "derrotó a %s", E_DEATH = "murió en %s",
    E_ITEM = "obtuvo %s", E_SKILL = "%s llegó a %d", E_MOUNT = "nueva montura: %s",
    LANG_SET = "Idioma: %s",
  },
  pt = {
    TAB_PARTY = "Companheiros", TAB_CHRONICLE = "Crônica", YOU = "Você", LANGUAGE = "Idioma",
    SEEN = "visto %s", UPDATED = "últimas notícias %s",
    NOW = "agora mesmo", MIN = "há %d min", HOUR = "há %d h", DAY = "há %d d",
    AWAY_TITLE = "Enquanto você esteve fora", AWAY_NONE = "Ainda não há notícias dos seus companheiros.", AWAY_OPEN = "Abrir Ravenwatch",
    NO_FRIENDS = "Ainda não há notícias dos seus companheiros. O Huginn está rodando no computador deles e no seu?",
    EMPTY_LOG = "A crônica ainda está vazia.",
    LEVEL_RANGE = "nível %d -> %d", BOSSES = "%d chefes derrotados", DEATHS = "morreu %d vezes", NOW_IN = "agora em %s", ILVL = "nv. item %d",
    E_LEVEL = "alcançou o nível %d", E_ZONE = "descobriu %s", E_BOSS = "derrotou %s", E_DEATH = "morreu em %s",
    E_ITEM = "obteve %s", E_SKILL = "%s chegou a %d", E_MOUNT = "nova montaria: %s",
    LANG_SET = "Idioma: %s",
  },
  it = {
    TAB_PARTY = "Compagni", TAB_CHRONICLE = "Cronaca", YOU = "Tu", LANGUAGE = "Lingua",
    SEEN = "visto %s", UPDATED = "ultime notizie %s",
    NOW = "proprio ora", MIN = "%d min fa", HOUR = "%d h fa", DAY = "%d g fa",
    AWAY_TITLE = "Mentre eri via", AWAY_NONE = "Ancora nessuna notizia dai tuoi compagni.", AWAY_OPEN = "Apri Ravenwatch",
    NO_FRIENDS = "Ancora nessuna notizia dai tuoi compagni. Huginn è attivo sul loro computer e sul tuo?",
    EMPTY_LOG = "La cronaca è ancora vuota.",
    LEVEL_RANGE = "livello %d -> %d", BOSSES = "%d boss sconfitti", DEATHS = "morto %d volte", NOW_IN = "ora in: %s", ILVL = "liv. ogg. %d",
    E_LEVEL = "ha raggiunto il livello %d", E_ZONE = "ha scoperto %s", E_BOSS = "ha sconfitto %s", E_DEATH = "è morto: %s",
    E_ITEM = "ha ottenuto %s", E_SKILL = "%s a %d", E_MOUNT = "nuova cavalcatura: %s",
    LANG_SET = "Lingua: %s",
  },
  ru = {
    TAB_PARTY = "Соратники", TAB_CHRONICLE = "Летопись", YOU = "Вы", LANGUAGE = "Язык",
    SEEN = "заходил(а) %s", UPDATED = "новости %s",
    NOW = "только что", MIN = "%d мин. назад", HOUR = "%d ч назад", DAY = "%d дн. назад",
    AWAY_TITLE = "Пока вас не было", AWAY_NONE = "От соратников пока нет новостей.", AWAY_OPEN = "Открыть Ravenwatch",
    NO_FRIENDS = "От соратников пока нет новостей. Запущен ли Huginn на их компьютере и на вашем?",
    EMPTY_LOG = "Летопись пока пуста.",
    LEVEL_RANGE = "уровень %d -> %d", BOSSES = "убито боссов: %d", DEATHS = "смертей: %d", NOW_IN = "сейчас: %s", ILVL = "ур. предм. %d",
    E_LEVEL = "достиг(ла) %d-го уровня", E_ZONE = "открыл(а) %s", E_BOSS = "победил(а) %s", E_DEATH = "погиб(ла): %s",
    E_ITEM = "получил(а) %s", E_SKILL = "%s: %d", E_MOUNT = "новый транспорт: %s",
    LANG_SET = "Язык: %s",
  },
  ko = {
    TAB_PARTY = "동료", TAB_CHRONICLE = "연대기", YOU = "나", LANGUAGE = "언어",
    SEEN = "%s 접속", UPDATED = "최근 소식 %s",
    NOW = "방금", MIN = "%d분 전", HOUR = "%d시간 전", DAY = "%d일 전",
    AWAY_TITLE = "자리를 비운 동안", AWAY_NONE = "아직 동료들의 소식이 없습니다.", AWAY_OPEN = "Ravenwatch 열기",
    NO_FRIENDS = "아직 동료들의 소식이 없습니다. 동료와 내 컴퓨터에서 Huginn이 실행 중인가요?",
    EMPTY_LOG = "연대기가 아직 비어 있습니다.",
    LEVEL_RANGE = "레벨 %d -> %d", BOSSES = "우두머리 %d 처치", DEATHS = "%d번 사망", NOW_IN = "현재 위치: %s", ILVL = "아이템 레벨 %d",
    E_LEVEL = "%d레벨 달성", E_ZONE = "%s 발견", E_BOSS = "%s 처치", E_DEATH = "%s에서 사망",
    E_ITEM = "%s 획득", E_SKILL = "%s %d 달성", E_MOUNT = "새 탈것: %s",
    LANG_SET = "언어: %s",
  },
  zh = {
    TAB_PARTY = "同伴", TAB_CHRONICLE = "编年史", YOU = "你", LANGUAGE = "语言",
    SEEN = "最后上线：%s", UPDATED = "最新消息：%s",
    NOW = "刚刚", MIN = "%d分钟前", HOUR = "%d小时前", DAY = "%d天前",
    AWAY_TITLE = "你不在的时候", AWAY_NONE = "还没有同伴的消息。", AWAY_OPEN = "打开 Ravenwatch",
    NO_FRIENDS = "还没有同伴的消息。你和同伴的电脑上都在运行 Huginn 吗？",
    EMPTY_LOG = "编年史还是空的。",
    LEVEL_RANGE = "等级 %d -> %d", BOSSES = "击败首领 %d 个", DEATHS = "死亡 %d 次", NOW_IN = "当前位置：%s", ILVL = "物品等级 %d",
    E_LEVEL = "达到 %d 级", E_ZONE = "发现了%s", E_BOSS = "击败了%s", E_DEATH = "在%s阵亡",
    E_ITEM = "获得了%s", E_SKILL = "%s达到 %d", E_MOUNT = "新坐骑：%s",
    LANG_SET = "语言：%s",
  },
  tw = {
    TAB_PARTY = "同伴", TAB_CHRONICLE = "編年史", YOU = "你", LANGUAGE = "語言",
    SEEN = "最後上線：%s", UPDATED = "最新消息：%s",
    NOW = "剛剛", MIN = "%d分鐘前", HOUR = "%d小時前", DAY = "%d天前",
    AWAY_TITLE = "你不在的時候", AWAY_NONE = "還沒有同伴的消息。", AWAY_OPEN = "開啟 Ravenwatch",
    NO_FRIENDS = "還沒有同伴的消息。你和同伴的電腦上都在執行 Huginn 嗎？",
    EMPTY_LOG = "編年史還是空的。",
    LEVEL_RANGE = "等級 %d -> %d", BOSSES = "擊敗首領 %d 個", DEATHS = "死亡 %d 次", NOW_IN = "目前位置：%s", ILVL = "物品等級 %d",
    E_LEVEL = "達到 %d 級", E_ZONE = "發現了%s", E_BOSS = "擊敗了%s", E_DEATH = "在%s陣亡",
    E_ITEM = "獲得了%s", E_SKILL = "%s達到 %d", E_MOUNT = "新坐騎：%s",
    LANG_SET = "語言：%s",
  },
  tr = {
    TAB_PARTY = "Yoldaşlar", TAB_CHRONICLE = "Seyir Defteri", YOU = "Sen", LANGUAGE = "Dil",
    SEEN = "son görülme %s", UPDATED = "son haber %s",
    NOW = "az önce", MIN = "%d dk önce", HOUR = "%d sa önce", DAY = "%d gün önce",
    AWAY_TITLE = "Sen yokken", AWAY_NONE = "Yoldaşlarından henüz haber yok.", AWAY_OPEN = "Ravenwatch'ı aç",
    NO_FRIENDS = "Yoldaşlarından henüz haber yok. Huginn hem senin hem onların bilgisayarında çalışıyor mu?",
    EMPTY_LOG = "Seyir defterine henüz bir şey yazılmadı.",
    LEVEL_RANGE = "seviye %d -> %d", BOSSES = "%d boss devirdi", DEATHS = "%d kez öldü", NOW_IN = "şu an %s", ILVL = "eşya sv. %d",
    E_LEVEL = "%d. seviyeye ulaştı", E_ZONE = "%s bölgesini keşfetti", E_BOSS = "%s bossunu devirdi", E_DEATH = "%s bölgesinde öldü",
    E_ITEM = "%s kazandı", E_SKILL = "%s %d oldu", E_MOUNT = "yeni binek: %s",
    LANG_SET = "Dil: %s",
  },
}

ns.lang = "en"
ns.L = setmetatable({}, {
  __index = function(_, k)
    if k == "TITLE" then return "Ravenwatch" end
    if k == "HELP" then return "/ravenwatch  |  /ravenwatch away  |  /ravenwatch lang " .. table.concat(ns.LANGS, "|") end
    return strings[ns.lang][k] or strings.en[k] or k
  end,
})

-- nil or "auto" follows the game client's language.
ns.SetLang = function(code)
  if code == nil or code == "auto" then code = CLIENT[GetLocale and GetLocale() or ""] or "en" end
  if strings[code] then ns.lang = code return true end
end

ns.strings = strings -- for tests
