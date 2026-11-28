local WCH = _G.CrateScout or {}
_G.CrateScout = WCH

local clientLocale = GetLocale and GetLocale() or "enUS"
WCH.Locale = clientLocale
WCH.Language = "auto"

local translations = {
    enUS = {
        ["Reward label"] = "Reward:",
        ["Purchase scan required"] = "Scan prices before buying.",
        ["Purchase scan ready"] = "Prices are current. Click Buy.",
    },
    zhCN = {
        ["Your first filled crate gives you %s. Use it to start the one-time reputation quest."] = "首次装满箱子时会获得%s。使用它可开启一次性声望任务。",
        ["Quest already completed."] = "任务已完成。",
        ["Deliver the label to %s."] = "将运单交给%s。",
        ["Click to open the map at the turn-in location."] = "点击打开地图并标记交付地点。",
        ["Open %s, %s or %s to receive a random crafting order of that tier. Complete the order to earn reputation."] = "打开%s、%s或%s，即可获得一个对应等级的随机工匠订单。完成订单可获得声望。",
        ["Dianne Softstep"] = "黛安·轻步",
        ["Kurvelk Shadowhoof"] = "库尔维克·影蹄",
        ["Shipping Label"] = "运单",
        ["Sealed Journeyman's Writ"] = "密封的熟练工匠文书",
        ["Sealed Expert's Writ"] = "密封的专家工匠文书",
        ["Sealed Artisan's Writ"] = "密封的大师工匠文书",
        ["Marcy Baker in Redridge Mountains"] = "赤脊山的玛茜·贝克",
        ["Dokimi near the Crossroads"] = "十字路口附近的多基米",
        ["Once you reach Friendly, buy a forged receipt from %s for 15 %s. Attach it to an empty crate and take the crate to %s."] = "声望达到友善后，向%s购买伪造的收据，价格为15 %s。将收据贴在空箱上，再把箱子交给%s。",
        ["Click to open the map at the vendor."] = "点击打开地图并标记商人的位置。",
        ["Waypoint unavailable (%s, %.1f, %.1f)."] = "无法设置标记（%s，%.1f，%.1f）。",
        ["Hated"] = "仇恨",
        ["Hostile"] = "敌对",
        ["Unfriendly"] = "冷淡",
        ["Azeroth Commerce Authority"] = "艾泽拉斯贸易局",
        ["Durotar Supply and Logistics"] = "杜隆塔尔后勤补给局",
        ["Seal your first crate, then take its shipping label to Marcy Baker in Redridge Mountains. You can do this once."] = "封好第一个箱子后，将获得的运单交给赤脊山的玛茜·贝克。该任务只能完成一次。",
        ["Seal your first crate, then take its shipping label to Dokimi near the Crossroads. You can do this once."] = "封好第一个箱子后，将获得的运单交给十字路口附近的多基米。该任务只能完成一次。",
        ["How to earn reputation"] = "如何获得声望",
        ["Method"] = "途径",
        ["Reputation points"] = "声望点数",
        ["Rewards are shown before character bonuses."] = "显示的奖励不含角色加成。",
        ["What to do"] = "如何完成",
        ["First crate’s shipping label"] = "首个箱子的运单",
        ["Craftsman's writs"] = "工匠文书",
        ["Empty crate with a receipt"] = "附有收据的空箱",
        ["Deliver the requested goods. The three amounts correspond to Journeyman, Expert and Artisan writs."] = "将所需物品交给委托人。中级、高级和大师级文书分别奖励左列对应的声望。",
        ["Filled crates award Merchant's Favor. Ordinary crate turn-ins grant no reputation."] = "上交装满的箱子可获得商人青睐。常规交箱不会增加声望。",
        ["Reputation unavailable"] = "暂无声望数据",
        ["This session: %+d"] = "本次登录：%+d",
        ["Highest rank reached"] = "已达最高等级",
        ["Next rank: %s (%d remaining)"] = "下一等级：%s（还差 %d）",
        ["You already handed in the label from your first sealed crate. This is a one-time quest."] = "你已交付首个封好的箱子上的运单。这是一次性任务。",
        ["Once Friendly, buy a Forged Delivery Receipt from the scribe for 15 Favor. Use it on an empty crate and turn the crate in at the trade camp."] = "达到友善后，向抄写员花费15枚商人青睐购买伪造的收据。将收据用于空箱，再到贸易营地交箱。",
        ["Buy a Forged Delivery Receipt from the scribe for 15 Favor. Use it on an empty crate and turn the crate in at the trade camp."] = "向抄写员花费15枚商人青睐购买伪造的收据。将收据用于空箱，再到贸易营地交箱。",
        ["Lowest saved price: %s — %s"] = "扫描最低价：%s — %s",
        ["Interface language"] = "界面语言",
        ["Game language"] = "跟随游戏语言",
        ["Item names and game tooltips use the game language."] = "物品名称和游戏提示使用游戏客户端的语言。",
        ["Neutral"] = "中立",
        ["Friendly"] = "友善",
        ["Honored"] = "尊敬",
        ["Revered"] = "崇敬",
        ["Exalted"] = "崇拜",
        ["[Debug]"] = "[调试]",
        ["Settings"] = "设置",
        ["Minimap button"] = "小地图按钮",
        ["Show minimap button"] = "显示按钮",
        ["Hide minimap button"] = "隐藏按钮",
        ["Page on first open"] = "首次打开时的页面",
        ["Last opened"] = "上次打开的页面",
        ["Table density"] = "表格行距",
        ["Regular density"] = "标准",
        ["Compact density"] = "紧凑",
        ["Reset window size and position"] = "重置窗口大小和位置",
        ["Crate"] = "补给箱",
        ["Reward"] = "奖励",
        ["Actions"] = "操作",
        ["Prices"] = "价格",
        ["By lots"] = "按挂单",
        ["Estimate"] = "估算",
        ["No prices"] = "暂无价格",
        ["Scan"] = "扫描",
        ["Left-click to open or close the window."] = "左键点击打开或关闭窗口。",
        ["Drag to move around the minimap."] = "拖动可沿小地图边缘移动按钮。",
        ["Rewards"] = "奖励",
        ["Reward categories"] = "奖励分类",
        ["Rewards for Merchant's Favor"] = "商人青睐兑换奖励",
        ["Item"] = "物品",
        ["Faction"] = "阵营",
        ["Reputation"] = "声望",
        ["Orders"] = "订单",

        ["Deliver"] = "交付物品",
        ["Quest item"] = "委托物品",
        ["Profession"] = "专业",
        ["Turn in at"] = "交付地点",
        ["Orders from %s: %d"] = "来自%s的订单：%d",
        ["Skill"] = "技能等级",
        ["Price"] = "价格",
        ["Alliance"] = "联盟",
        ["Horde"] = "部落",
        ["Unconfirmed"] = "待确认",
        ["Alchemy"] = "炼金术",
        ["Blacksmithing"] = "锻造",
        ["Cooking"] = "烹饪",
        ["Enchanting"] = "附魔",
        ["Engineering"] = "工程学",
        ["Leatherworking"] = "制皮",
        ["Tailoring"] = "裁缝",
        ["Miscellaneous"] = "杂项",
        ["Crate list"] = "补给箱列表",
        ["Select a crate"] = "请选择补给箱",
        ["Scan crate"] = "扫描补给箱",
        ["Cancel"] = "取消",
        ["Reagents and auction prices"] = "材料和拍卖行价格",
        ["Reagent"] = "材料",
        ["Needed"] = "所需数量",
        ["Unit price"] = "单价",
        ["Per 1 %s"] = "每 1 %s",
        ["Price per 1 %s:"] = "每 1 %s 的价格：",
        ["reward"] = "枚代币",
        ["Total cost"] = "合计",
        ["Total to pay:"] = "应付总额：",
        ["Empty crate: %s"] = "空箱：%s",
        ["Reward: %d Merchant's Favor"] = "奖励：%d 枚商人青睐",
        ["Reward: %d"] = "奖励：%d",
        ["Required: %d  |  Unit price: %s\nTotal: %s  |  Per reward: %s"] = "所需：%d  |  单价：%s\n合计：%s  |  每枚代币：%s",
        ["Required: %d\nNo price data"] = "所需：%d\n暂无价格数据",
        ["Required: %d"] = "所需：%d",
        ["Required label"] = "所需：",
        ["Total label"] = "合计：",
        ["Price per 1"] = "单价",
        ["Crate price: %s"] = "补给箱价格：%s",
        ["No crate price"] = "暂无补给箱价格",
        ["Best option:"] = "最划算的选项：",
        ["Best option unavailable"] = "暂无可比较的选项",
        ["Statistics"] = "统计",
        ["Price estimate"] = "价格估算",
        ["Based on found lots"] = "按找到的挂单计算",
        ["Estimates use saved unit prices. Lot-based totals cover the crate and the required reagents at the time of the scan."] = "估算使用已保存的单价。按挂单计算的总价包含扫描时的补给箱和所需材料费用。",
        ["Scan all prices"] = "扫描全部价格",
        ["Cancel scan all"] = "取消全部扫描",
        ["Checking prices in groups: %d–%d of %d"] = "正在查询第 %d–%d 件物品，共 %d 件",
        ["Bulk search unavailable. Checking items individually…"] = "批量搜索不可用，正在逐件查询…",
        ["Scan all complete."] = "全部扫描完成。",
        ["%s\nUpdated crates: %d/%d."] = "%s\n已更新补给箱：%d/%d。",
        ["Auction House did not become ready."] = "拍卖行未能接受新请求，已停止扫描。",
        ["Sort by price per reward"] = "按每 1 %s 的价格从低到高排序",
        ["Scan prices"] = "扫描价格",
        ["Buy"] = "购买",
        ["Purchase scan required"] = "请先扫描价格再购买。",
        ["Purchase scan ready"] = "价格仍然有效。点击“购买”。",
        ["Scan is stale; scan again before buying."] = "扫描结果已过期，请重新扫描后再购买。",
        ["Scan did not find exact purchase quantities; scan prices again."] = "未找到符合所需数量的挂单，请重新扫描。",
        ["Auction offer expired; scan prices again."] = "挂单已失效，请重新扫描价格。",
        ["Purchase data ready. Confirm each purchase in the Auction House."] = "购买数据已就绪，请在拍卖行逐笔确认。",
        ["Crate purchased. Looking up reagent lots…"] = "已购买补给箱，正在查找材料挂单…",
        ["Crate purchased. Click Buy to confirm the reagents."] = "已购买补给箱。点击“购买”以确认购买材料。",
        ["Crate purchased. Could not refresh reagent lots."] = "已购买补给箱，但无法刷新材料挂单。",
        ["Crate purchased. No reagent lots for the required quantity."] = "已购买补给箱，但未找到满足数量要求的材料挂单。",
        ["Crate purchased. The reagent offer expired."] = "已购买补给箱，但材料挂单已失效。",
        ["Some reagents were purchased. The remaining offers expired."] = "已购买部分材料，其余挂单已失效。",
        ["Purchase confirmation was not received. Check the auction before trying again."] = "未收到购买确认。请检查拍卖行后再试。",
        ["Purchase sequence: crate first, then %s ×%d"] = "购买顺序：先买补给箱，再买 %s ×%d",
        ["Open the Auction House before buying."] = "请先打开拍卖行再购买。",
        ["Finish or cancel the purchase sequence first."] = "请先完成或取消当前购买流程。",
        ["The Auction House purchase window is unavailable."] = "拍卖行购买窗口不可用。",
        ["Confirm the purchase in the Auction House."] = "请在拍卖行窗口确认购买。",
        ["Next lot for %s is ready. Confirm each lot in the Auction House."] = "已找到下一笔 %s 挂单，请在拍卖行逐笔确认。",
        ["Purchase sequence complete."] = "购买流程已完成。",
        ["Purchase sequence cancelled."] = "购买流程已取消。",
        ["Auction House closed; purchase sequence cancelled."] = "拍卖行已关闭，购买流程已取消。",
        ["Scanning…"] = "正在扫描…",
        ["Last scan: %s"] = "上次扫描：%s",
        ["Scan date unavailable"] = "未保存扫描日期",
        ["Not scanned yet"] = "尚未扫描",
        ["Material expense; crate price missing: %s"] = "材料费用：%s；暂无补给箱价格",
        ["Total expense label"] = "总费用：",
        ["Material cost label"] = "材料费用：",
        ["Reward label"] = "奖励：",
        ["Crate price label"] = "补给箱价格：",
        ["Price per reward label"] = "每枚代币费用",
        ["No saved scans yet."] = "尚无已保存的扫描结果。",
        ["Total expense: %s"] = "总费用：%s",
        ["Currency"] = "货币",
        ["Total: %s"] = "合计：%s",
        ["%d. %s ×%d  |  %s each  |  Total %s  |  %s / Favor"] = "%d. %s ×%d  |  单价 %s  |  合计 %s  |  每枚代币 %s",
        ["No successful scan yet"] = "尚未成功扫描",
        ["Last successful scan: %s"] = "上次成功扫描：%s",
        ["No price data"] = "暂无价格数据",
        ["Recipe data is not configured yet."] = "尚未配置材料列表。",
        ["Crate Helper"] = "补给箱助手",
        ["Crates"] = "补给箱",
        ["Apprentice"] = "学徒",
        ["Journeyman"] = "熟练",
        ["Expert"] = "专家",
        ["Artisan"] = "大师",

        ["Apprentice Herbs"] = "草药",
        ["Apprentice Ore"] = "矿石",
        ["Apprentice Textiles"] = "纺织品",
        ["Apprentice Curiosities"] = "奇物",
        ["Apprentice Fabrics"] = "布料与皮革",
        ["Apprentice Ingots"] = "金属锭",
        ["Apprentice Parts"] = "零件",
        ["Journeyman Herbs"] = "草药",
        ["Journeyman Ore"] = "矿石",
        ["Journeyman Textiles"] = "纺织品",
        ["Journeyman Curiosities"] = "奇物",
        ["Journeyman Fabrics"] = "布料与皮革",
        ["Journeyman Ingots"] = "金属锭",
        ["Journeyman Parts"] = "零件",
        ["Earthly Expert Herbs"] = "地生草药",
        ["Flowering Expert Herbs"] = "开花草药",
        ["Expert Ore"] = "矿石",
        ["Expert Textiles"] = "纺织品",
        ["Expert Curiosities"] = "奇物",
        ["Expert Fabrics"] = "布料与皮革",
        ["Expert Ingots"] = "金属锭",
        ["Expert Parts"] = "零件",
        ["Earthly Artisan Herbs"] = "地生草药",
        ["Flowering Artisan Herbs"] = "开花草药",
        ["Artisan Ore"] = "矿石",
        ["Artisan Textiles"] = "纺织品",
        ["Artisan Curiosities"] = "奇物",
        ["Artisan Fabrics"] = "布料与皮革",
        ["Artisan Ingots"] = "金属锭",
        ["Artisan Parts"] = "零件",

        ["A scan is already in progress."] = "扫描正在进行。",
        ["Open the Auction House before scanning."] = "请先打开拍卖行再扫描。",
        ["The Auction House search API is unavailable in this client."] = "当前客户端无法使用拍卖行搜索接口。",
        ["This crate has no reagent options to scan."] = "该补给箱没有可扫描的材料选项。",
        ["Missing Item ID for %s; scan stopped."] = "找不到 %s 的物品 ID，已停止扫描。",
        ["Missing crate Item ID; scan stopped."] = "找不到补给箱的物品 ID，已停止扫描。",
        ["Preparing scan…"] = "正在准备扫描…",
        ["Checking Auction House…"] = "正在检查拍卖行…",
        ["Checking Auction House %d/%d: %s"] = "正在检查拍卖行 %d/%d：%s",
        ["Waiting for Auction House… (%d/%d)"] = "正在等待拍卖行…（%d/%d）",
        ["Preparing query %d/%d: %s"] = "正在准备查询 %d/%d：%s",
        ["Scanning %d/%d: %s"] = "正在扫描 %d/%d：%s",
        ["No response; retrying %d/%d: %s"] = "未收到响应，正在重试 %d/%d：%s",
        ["Scan stopped while preparing. Check Lua errors."] = "扫描在准备时停止。请查看 Lua 错误。",
        ["Scan complete: prices found for %d/%d reagents."] = "扫描完成，已找到 %d/%d 种材料的价格。",
        ["Scan complete: prices found for %d/%d items."] = "扫描完成，已找到 %d/%d 件物品的价格。",
        ["Scan complete; no auction prices were found."] = "扫描完成，未找到拍卖行价格。",
        ["Scan cancelled."] = "扫描已取消。",
        ["Auction House closed; scan cancelled."] = "拍卖行已关闭，扫描已取消。",
        ["Version %s"] = "版本 %s",
        ["Version %s loaded."] = "已加载版本 %s。",
        ["Database initialized."] = "数据库已初始化。",
        ["Interface initialized."] = "界面已初始化。",
        ["WARNING: Module not found: %s"] = "警告：找不到模块 %s",
        ["Module loaded: %s"] = "已加载模块：%s",
        ["Scan preparation failed: %s"] = "扫描准备失败：%s",
        ["Auction query failed: %s"] = "拍卖行查询失败：%s",
        ["Could not read auction results: %s"] = "无法读取拍卖行结果：%s",
        ["Item #%d"] = "物品 #%d",
    },
    ruRU = {
        ["Your first filled crate gives you %s. Use it to start the one-time reputation quest."] = "При первом наполнении ящика вы получаете %s. Используйте предмет, чтобы начать разовое задание на репутацию.",
        ["Quest already completed."] = "Задание уже выполнено.",
        ["Deliver the label to %s."] = "Отнесите накладную %s.",
        ["Click to open the map at the turn-in location."] = "Нажмите, чтобы открыть карту с меткой места сдачи.",
        ["Open %s, %s or %s to receive a random crafting order of that tier. Complete the order to earn reputation."] = "Откройте %s, %s или %s, чтобы получить случайный ремесленный заказ соответствующего уровня. Выполните заказ, чтобы заработать репутацию.",
        ["Shipping Label"] = "Транспортная этикетка",
        ["Sealed Journeyman's Writ"] = "Запечатанное задание подмастерья",
        ["Sealed Expert's Writ"] = "Запечатанное задание умельца",
        ["Sealed Artisan's Writ"] = "Запечатанное задание искусника",
        ["Marcy Baker in Redridge Mountains"] = "Марси Бейкер в Красногорье",
        ["Dokimi near the Crossroads"] = "Докими у Перекрёстка",
        ["Once you reach Friendly, buy a forged receipt from %s for 15 %s. Attach it to an empty crate and take the crate to %s."] = "Когда ваша репутация достигнет уровня «Дружелюбие», купите у %s поддельную квитанцию за 15 %s. Прикрепите квитанцию к пустому ящику и отнесите ящик %s.",
        ["Click to open the map at the vendor."] = "Нажмите, чтобы открыть карту с меткой продавца.",
        ["Waypoint unavailable (%s, %.1f, %.1f)."] = "Не удалось поставить метку (%s, %.1f, %.1f).",
        ["Hated"] = "Ненависть",
        ["Hostile"] = "Враждебность",
        ["Unfriendly"] = "Неприязнь",
        ["Azeroth Commerce Authority"] = "Азеротское торговое управление",
        ["Durotar Supply and Logistics"] = "Дуротарские снабжение и логистика",
        ["Seal your first crate, then take its shipping label to Marcy Baker in Redridge Mountains. You can do this once."] = "Запечатайте первый ящик. Полученную накладную отнесите Марси Бейкер в Красногорье. Задание разовое.",
        ["Seal your first crate, then take its shipping label to Dokimi near the Crossroads. You can do this once."] = "Запечатайте первый ящик. Полученную накладную отнесите Докими у Перекрёстка. Задание разовое.",
        ["How to earn reputation"] = "Как получить репутацию",
        ["Method"] = "Способ",
        ["Reputation points"] = "Очки репутации",
        ["Rewards are shown before character bonuses."] = "Награда указана без учёта бонусов персонажа.",
        ["What to do"] = "Что нужно сделать",
        ["First crate’s shipping label"] = "Накладная с первого ящика",
        ["Craftsman's writs"] = "Ремесленные заказы",
        ["Empty crate with a receipt"] = "Пустой ящик с квитанцией",
        ["Deliver the requested goods. The three amounts correspond to Journeyman, Expert and Artisan writs."] = "Доставьте товары заказчику. Награда зависит от уровня заказа — подмастерье, эксперт или искусник.",
        ["Filled crates award Merchant's Favor. Ordinary crate turn-ins grant no reputation."] = "За обычную сдачу заполненного ящика вы получаете жетоны. Репутация за неё не начисляется.",
        ["Reputation unavailable"] = "Нет данных о репутации",
        ["This session: %+d"] = "За сессию: %+d",
        ["Highest rank reached"] = "Достигнут высший ранг",
        ["Next rank: %s (%d remaining)"] = "Следующий ранг — %s (осталось %d)",
        ["You already handed in the label from your first sealed crate. This is a one-time quest."] = "Вы уже сдали накладную с первого запечатанного ящика. Это разовое задание.",
        ["Once Friendly, buy a Forged Delivery Receipt from the scribe for 15 Favor. Use it on an empty crate and turn the crate in at the trade camp."] = "С Дружелюбия купите у писца поддельную квитанцию за 15 жетонов. Примените её к пустому ящику и сдайте его в торговом лагере.",
        ["Buy a Forged Delivery Receipt from the scribe for 15 Favor. Use it on an empty crate and turn the crate in at the trade camp."] = "Купите у писца поддельную квитанцию за 15 жетонов. Примените её к пустому ящику и сдайте его в торговом лагере.",
        ["Lowest saved price: %s — %s"] = "Дешевле всего по сканам: %s — %s",
        ["Interface language"] = "Язык интерфейса",
        ["Game language"] = "Язык игры",
        ["Item names and game tooltips use the game language."] = "Названия предметов и игровые подсказки отображаются на языке игры.",
        ["Neutral"] = "Равнодушие",
        ["Friendly"] = "Дружелюбие",
        ["Honored"] = "Уважение",
        ["Revered"] = "Почтение",
        ["Exalted"] = "Превознесение",
        ["[Debug]"] = "[Отладка]",
        ["Settings"] = "Настройки",
        ["Minimap button"] = "Кнопка на миникарте",
        ["Show minimap button"] = "Показать кнопку",
        ["Hide minimap button"] = "Скрыть кнопку",
        ["Page on first open"] = "Раздел при первом открытии",
        ["Last opened"] = "Последний открытый",
        ["Table density"] = "Плотность таблиц",
        ["Regular density"] = "Обычная",
        ["Compact density"] = "Компактная",
        ["Reset window size and position"] = "Сбросить размер и положение окна",
        ["Crate"] = "Ящик",
        ["Reward"] = "Награда",
        ["Actions"] = "Действия",
        ["Prices"] = "Цены",
        ["By lots"] = "По лотам",
        ["Estimate"] = "Оценка",
        ["No prices"] = "Нет цен",
        ["Scan"] = "Сканировать",
        ["Left-click to open or close the window."] = "ЛКМ — открыть или закрыть окно.",
        ["Drag to move around the minimap."] = "Перетащите, чтобы переместить кнопку по краю миникарты.",
        ["Rewards"] = "Награды",
        ["Reward categories"] = "Категории наград",
        ["Rewards for Merchant's Favor"] = "Награды за жетоны",
        ["Item"] = "Предмет",
        ["Faction"] = "Фракция",
        ["Reputation"] = "Репутация",
        ["Orders"] = "Заказы",

        ["Deliver"] = "Что доставить",
        ["Quest item"] = "Предмет заказа",
        ["Profession"] = "Профессия",
        ["Turn in at"] = "Куда сдать",
        ["Orders from %s: %d"] = "Заказов из %s: %d",
        ["Skill"] = "Навык",
        ["Price"] = "Цена",
        ["Alliance"] = "Альянс",
        ["Horde"] = "Орда",
        ["Unconfirmed"] = "Не уточнено",
        ["Alchemy"] = "Алхимия",
        ["Blacksmithing"] = "Кузнечное дело",
        ["Cooking"] = "Кулинария",
        ["Enchanting"] = "Наложение чар",
        ["Engineering"] = "Инженерное дело",
        ["Leatherworking"] = "Кожевничество",
        ["Tailoring"] = "Портняжное дело",
        ["Miscellaneous"] = "Разное",
        ["Crate list"] = "Список ящиков",
        ["Select a crate"] = "Выберите ящик",
        ["Scan crate"] = "Сканировать ящик",
        ["Cancel"] = "Отмена",
        ["Reagents and auction prices"] = "Материалы и цены на аукционе",
        ["Reagent"] = "Реагент",
        ["Needed"] = "Нужно",
        ["Unit price"] = "За штуку",
        ["Per 1 %s"] = "За 1 %s",
        ["Price per 1 %s:"] = "Цена за 1 %s:",
        ["reward"] = "награду",
        ["Total cost"] = "Всего",
        ["Total to pay:"] = "Итого к оплате:",
        ["Empty crate: %s"] = "Пустой ящик: %s",
        ["Reward: %d Merchant's Favor"] = "Награда: %d ед. благосклонности торговцев",
        ["Reward: %d"] = "Награда: %d",
        ["Required: %d  |  Unit price: %s\nTotal: %s  |  Per reward: %s"] = "В ящике: %d  |  Цена за шт.: %s\nВсего: %s  |  На награду: %s",
        ["Required: %d\nNo price data"] = "В ящике: %d\nНет данных о цене",
        ["Required: %d"] = "В ящике: %d",
        ["Required label"] = "В ящике:",
        ["Total label"] = "Всего:",
        ["Price per 1"] = "Цена за 1",
        ["Crate price: %s"] = "Цена ящика: %s",
        ["No crate price"] = "Нет данных о цене ящика",
        ["Best option:"] = "Лучший вариант:",
        ["Best option unavailable"] = "Нет выгодного варианта",
        ["Statistics"] = "Статистика",
        ["Price estimate"] = "Оценка суммы",
        ["Based on found lots"] = "По найденным лотам",
        ["Estimates use saved unit prices. Lot-based totals cover the crate and the required reagents at the time of the scan."] = "«Оценка суммы» использует сохранённые цены за штуку. «По найденным лотам» учитывает стоимость ящика и нужного количества реагентов на момент скана.",
        ["Scan all prices"] = "Сканировать всё",
        ["Cancel scan all"] = "Отменить общий скан",
        ["Checking prices in groups: %d–%d of %d"] = "Сканирую цены: предметы %d–%d из %d",
        ["Bulk search unavailable. Checking items individually…"] = "Поиск группой не ответил. Проверяю предметы по одному…",
        ["Scan all complete."] = "Общий скан завершён.",
        ["%s\nUpdated crates: %d/%d."] = "%s\nЯщиков обновлено: %d/%d.",
        ["Auction House did not become ready."] = "Аукцион не готов принять новый запрос. Скан остановлен.",
        ["Sort by price per reward"] = "Сортировка: цена за 1 %s — сначала дешевле",
        ["Scan prices"] = "Сканировать цены",
        ["Buy"] = "Купить",
        ["Purchase scan required"] = "Для покупки сначала нажмите «Сканировать цены».",
        ["Purchase scan ready"] = "Скан актуален. Нажмите «Купить».",
        ["Scan is stale; scan again before buying."] = "Скан устарел — просканируйте цены заново.",
        ["Scan did not find exact purchase quantities; scan prices again."] = "Скан не нашёл нужное количество лотов. Просканируйте цены заново.",
        ["Auction offer expired; scan prices again."] = "Предложение уже недоступно. Просканируйте цены заново.",
        ["Purchase data ready. Confirm each purchase in the Auction House."] = "Данные готовы. Подтверждайте каждую покупку в аукционе.",
        ["Crate purchased. Looking up reagent lots…"] = "Ящик куплен. Ищу лоты с реагентами…",
        ["Crate purchased. Click Buy to confirm the reagents."] = "Ящик куплен. Нажмите «Купить» для подтверждения покупки реагентов.",
        ["Crate purchased. Could not refresh reagent lots."] = "Ящик куплен. Не удалось обновить лоты с реагентами.",
        ["Crate purchased. No reagent lots for the required quantity."] = "Ящик куплен. Нет лотов на нужное количество реагентов.",
        ["Crate purchased. The reagent offer expired."] = "Ящик куплен. Предложение на реагенты устарело.",
        ["Some reagents were purchased. The remaining offers expired."] = "Часть реагентов куплена. Остальные предложения устарели.",
        ["Purchase confirmation was not received. Check the auction before trying again."] = "Подтверждение покупки не получено. Проверьте аукцион перед повторной попыткой.",
        ["Purchase sequence: crate first, then %s ×%d"] = "Порядок покупки: ящик, затем %s ×%d",
        ["Open the Auction House before buying."] = "Перед покупкой откройте аукцион.",
        ["Finish or cancel the purchase sequence first."] = "Сначала завершите или отмените последовательность покупок.",
        ["The Auction House purchase window is unavailable."] = "Окно покупки аукциона недоступно.",
        ["Confirm the purchase in the Auction House."] = "Подтвердите покупку в окне аукциона.",
        ["Next lot for %s is ready. Confirm each lot in the Auction House."] = "Следующий лот «%s» готов. Подтвердите его в окне аукциона.",
        ["Purchase sequence complete."] = "Последовательность покупок завершена.",
        ["Purchase sequence cancelled."] = "Последовательность покупок отменена.",
        ["Auction House closed; purchase sequence cancelled."] = "Аукцион закрыт; последовательность покупок отменена.",
        ["Scanning…"] = "Сканирование…",
        ["Last scan: %s"] = "Последнее сканирование: %s",
        ["Scan date unavailable"] = "Дата сканирования не сохранена",
        ["Not scanned yet"] = "Ещё не сканировался",
        ["Material expense; crate price missing: %s"] = "Расход на материалы: %s; цена ящика не найдена",
        ["Total expense label"] = "Общий расход:",
        ["Material cost label"] = "Стоимость материалов:",
        ["Reward label"] = "Награда:",
        ["Crate price label"] = "Цена ящика:",
        ["Price per reward label"] = "Цена за 1",
        ["No saved scans yet."] = "Сохранённых сканирований пока нет.",
        ["Total expense: %s"] = "Общий расход: %s",
        ["Currency"] = "Валюта",
        ["Total: %s"] = "Всего: %s",
        ["%d. %s ×%d  |  %s each  |  Total %s  |  %s / Favor"] = "%d. %s ×%d  |  %s за шт.  |  Всего %s  |  %s / ед. награды",
        ["No successful scan yet"] = "Сканирование ещё не выполнялось",
        ["Last successful scan: %s"] = "Последнее успешное сканирование: %s",
        ["No price data"] = "Нет данных о цене",
        ["Recipe data is not configured yet."] = "Список материалов ещё не настроен.",
        ["Crate Helper"] = "Помощник ящиков",
        ["Crates"] = "Ящики",
        ["Apprentice"] = "Ученик",
        ["Journeyman"] = "Подмастерье",
        ["Expert"] = "Эксперт",
        ["Artisan"] = "Искусник",

        ["Apprentice Herbs"] = "Травы",
        ["Apprentice Ore"] = "Руда",
        ["Apprentice Textiles"] = "Текстиль",
        ["Apprentice Curiosities"] = "Диковины",
        ["Apprentice Fabrics"] = "Ткань и кожа",
        ["Apprentice Ingots"] = "Слитки",
        ["Apprentice Parts"] = "Детали",
        ["Journeyman Herbs"] = "Травы",
        ["Journeyman Ore"] = "Руда",
        ["Journeyman Textiles"] = "Текстиль",
        ["Journeyman Curiosities"] = "Диковины",
        ["Journeyman Fabrics"] = "Ткань и кожа",
        ["Journeyman Ingots"] = "Слитки",
        ["Journeyman Parts"] = "Детали",
        ["Earthly Expert Herbs"] = "Земные травы",
        ["Flowering Expert Herbs"] = "Цветущие травы",
        ["Expert Ore"] = "Руда",
        ["Expert Textiles"] = "Текстиль",
        ["Expert Curiosities"] = "Диковины",
        ["Expert Fabrics"] = "Ткань и кожа",
        ["Expert Ingots"] = "Слитки",
        ["Expert Parts"] = "Детали",
        ["Earthly Artisan Herbs"] = "Земные травы",
        ["Flowering Artisan Herbs"] = "Цветущие травы",
        ["Artisan Ore"] = "Руда",
        ["Artisan Textiles"] = "Текстиль",
        ["Artisan Curiosities"] = "Диковины",
        ["Artisan Fabrics"] = "Ткань и кожа",
        ["Artisan Ingots"] = "Слитки",
        ["Artisan Parts"] = "Детали",

        ["A scan is already in progress."] = "Сканирование уже выполняется.",
        ["Open the Auction House before scanning."] = "Перед сканированием откройте аукцион.",
        ["The Auction House search API is unavailable in this client."] = "Поиск на аукционе недоступен в этой версии клиента.",
        ["This crate has no reagent options to scan."] = "Для этого ящика не задан список материалов.",
        ["Missing Item ID for %s; scan stopped."] = "Не найден ID предмета «%s»; сканирование остановлено.",
        ["Missing crate Item ID; scan stopped."] = "Не найден ID ящика; сканирование остановлено.",
        ["Preparing scan…"] = "Подготовка сканирования…",
        ["Checking Auction House…"] = "Проверка аукциона…",
        ["Checking Auction House %d/%d: %s"] = "Проверка аукциона %d/%d: %s",
        ["Waiting for Auction House… (%d/%d)"] = "Ожидание аукциона… (%d/%d)",
        ["Preparing query %d/%d: %s"] = "Подготовка запроса %d/%d: %s",
        ["Scanning %d/%d: %s"] = "Поиск %d/%d: %s",
        ["No response; retrying %d/%d: %s"] = "Нет ответа; повтор %d/%d: %s",
        ["Scan stopped while preparing. Check Lua errors."] = "Сканирование остановлено при подготовке. Проверьте ошибки Lua.",
        ["Scan complete: prices found for %d/%d reagents."] = "Сканирование завершено: найдены цены для %d/%d материалов.",
        ["Scan complete: prices found for %d/%d items."] = "Сканирование завершено: найдены цены для %d/%d предметов.",
        ["Scan complete; no auction prices were found."] = "Сканирование завершено: цены на аукционе не найдены.",
        ["Scan cancelled."] = "Сканирование отменено.",
        ["Auction House closed; scan cancelled."] = "Аукцион закрыт; сканирование отменено.",
        ["Version %s"] = "Версия %s",
        ["Version %s loaded."] = "Загружена версия %s.",
        ["Database initialized."] = "База данных загружена.",
        ["Interface initialized."] = "Интерфейс загружен.",
        ["WARNING: Module not found: %s"] = "ВНИМАНИЕ: модуль не найден: %s",
        ["Module loaded: %s"] = "Модуль загружен: %s",
        ["Scan preparation failed: %s"] = "Ошибка подготовки сканирования: %s",
        ["Auction query failed: %s"] = "Ошибка запроса аукциона: %s",
        ["Could not read auction results: %s"] = "Не удалось прочитать результаты аукциона: %s",
        ["Item #%d"] = "Предмет №%d",
    },
}

function WCH:ApplyLanguage(language)
    if not translations[language] then language = "auto" end
    self.Language = language
    local requestedLocale = language == "auto" and clientLocale or language
    self.Locale = translations[requestedLocale] and requestedLocale or "enUS"
end

function WCH:L(text, ...)
    local localized = translations[self.Locale] and translations[self.Locale][text] or text
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, localized, ...)
        if ok then
            return formatted
        end
    end
    return localized
end

function WCH:GetCrateCategoryName(crate)
    local localized = self:L(crate.name)
    if localized ~= crate.name then return localized end

    local withoutLevel = crate.name:gsub("^" .. crate.group .. " ", "")
    return (withoutLevel:gsub(" " .. crate.group .. " ", " ", 1))
end

function WCH:Message(key, ...)
    return { key = key, ... }
end

function WCH:FormatMessage(message)
    if type(message) ~= "table" then return message end
    local arguments = {}
    for index, argument in ipairs(message) do
        arguments[index] = self:FormatMessage(argument)
    end
    return self:L(message.key, unpack(arguments))
end

local function GetItemName(itemID)
    if not itemID then
        return nil
    end

    if C_Item and C_Item.GetItemInfo then
        local name, link = C_Item.GetItemInfo(itemID)
        if name and name ~= "" then
            return name, link
        end
    elseif GetItemInfo then
        local name, link = GetItemInfo(itemID)
        if name and name ~= "" then
            return name, link
        end
    end

    WCH.PendingItemInfo = WCH.PendingItemInfo or {}
    WCH.FailedItemInfo = WCH.FailedItemInfo or {}
    if not WCH.PendingItemInfo[itemID] and not WCH.FailedItemInfo[itemID] then
        WCH.PendingItemInfo[itemID] = true
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
        elseif GetItemInfo then
            GetItemInfo(itemID)
        end
    end

    return nil
end

function WCH:GetLocalizedItemName(itemID, fallback)
    return GetItemName(itemID) or fallback or self:L("Item #%d", itemID or 0)
end

-- Use the same quality color as the native item link, including named color codes.
function WCH:ColorItemName(itemID, text)
    local _, link = GetItemName(itemID)
    local color = link and link:match("^(|c.-)|Hitem:")
    return color and (color .. text .. "|r") or text
end

local itemEventFrame = CreateFrame("Frame")
itemEventFrame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
itemEventFrame:SetScript("OnEvent", function(_, _, itemID, success)
    if not itemID or not WCH.PendingItemInfo or not WCH.PendingItemInfo[itemID] then
        return
    end
    WCH.PendingItemInfo[itemID] = nil
    if success == false then
        WCH.FailedItemInfo = WCH.FailedItemInfo or {}
        WCH.FailedItemInfo[itemID] = true
    end
    if not WCH.Interface then return end

    if WCH.Interface.Page == "Rewards" then
        if success ~= false then WCH.Interface:RefreshRewardItem(itemID) end
    elseif WCH.Interface.Refresh then
        WCH.Interface:Refresh()
    else
        if WCH.Interface.RefreshList then WCH.Interface:RefreshList() end
        if WCH.Interface.RefreshDetails then WCH.Interface:RefreshDetails() end
    end
end)
