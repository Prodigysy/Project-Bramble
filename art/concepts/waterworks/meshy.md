# Корневые водоводы · концепты и Meshy

[Утверждённая карта](../root-waterworks-map-v3.png) · [Механики районов](../root-waterworks-map.md) · [Размеры и проходы игрового макета](../../../game/waterworks_preview.gd)

Уровень занимает **6400 × 3900 игровых единиц**. При нынешнем масштабе Godot это **128 × 78 единиц сцены**. Клетка черновика в 100 игровых единиц соответствует квадрату **2 × 2** в Godot. Высоты, ширину маршрутов и коллизии задаёт сцена. Корни, ящики и обломки располагаются по краям площадок, чтобы вокруг колокола, крана и на арене сохранялись обходы.

## Листы окружения

| Лист | Пространство | Детали для моделирования |
|---|---|---|
| [01 · Вход и разводной шлюз](01-gates.png) | Вход из Рощи, учебный затвор, переход и развилка к дворам и пойме. Два пути и их разница читаются с одной площадки. | Арка в корнях, корневая пробка, подъёмная створка, управляющий штурвал. Пробка, створка и штурвал нужны отдельными объектами. |
| [02 · Грузовые дворы и звонница](02-freight-and-bells.png) | Три открытых двора со складскими навесами и петля к звоннице. Колокола различаются диаметром, под каждым виден язык. | Кран, корзина Смолы, навес, колокол. Корзина отделена от крана. Язык отделён от колокола, чтобы воспроизводить подсказку и ответ игрока. |
| [03 · Сухая пойма и Угриная заводь](03-floodplain-and-eels.png) | Поваленный колокол оставляет два широких обхода. У заводи три плёса, берега служат маршрутом игрока. | Треснувший колокол, ветвь с лечебными плодами, корневая перемычка, угорь. Угри, вода и разрушаемые перемычки размещаются независимо. |
| [04 · Насосная, паром и гнездо](04-pump-ferry-hive.png) | Насосные колёса на краю открытого двора. Паром перекрывает канал между двумя причалами. У гнезда своя площадка и обратная тропа. | Колесо насосной, паром, швартовная скоба, стенка сот. Паром поворачивается вокруг центра, колёса вращаются на своей оси, стенка сот открывает брешь. |
| [05 · Арена Смотрителя и спуск](05-warden-arena.png) | Арена единым сухим настилом с тремя желобами вровень с полом. Пена указывает опасное русло. Спуск расположен за главным затвором. | Лопасть Смотрителя, плитка с желобом, лебёдка с противовесом, арка спуска. Желоба проходимы поперёк по всей длине, пену и воду добавляет Godot. |

## Два врага

[Лист врагов](06-enemies.png)

| Враг | Где встречается | Атака и ответ игрока |
|---|---|---|
| **Скрежетник** | Сухая пойма и двор насосной. Приземистый четырёхногий панцирник с одной широкой клешнёй. | Поднимает клешню перед широким взмахом. Сбоку можно обойти его к мягким пластинам на спине. Сброс воды разворачивает его и ненадолго обнажает уязвимое место. |
| **Брызгун** | Угриная заводь и края двора насосной. Высокий тонкий силуэт с раздутым горловым мешком. | Мешок светлеет, затем по зафиксированной линии идёт узкая струя. Игрок может уйти вбок или спрятаться за каменной опорой. У заводи брызгун может целиться в косяк, поэтому стоит вынудить его переключиться на героя. |

Бой со Смотрителем, его атаки и отдельные промты для корпуса и ручной створки собраны в [концепте босса](warden-boss.md).

## Общий промт для Meshy Agent

Прикрепить `root-waterworks-map-v3.png` к этому сообщению. Сначала попросить показать визуальный черновик, затем перейти к отдельным объектам из списка.

```text
Design Root Waterworks, a level for the original dark fantasy action roguelike Project Bramble. Use the attached map as the layout reference. First create one high-angle overview concept image and a list of modular 3D assets. Wait for approval before generating any 3D asset.

West to east: root-wrapped entrance and training sluice, a fork to upper open freight courts or a lower drained floodplain with a toppled bronze bell, the shared pump courtyard with twin wheels, a short ferry crossing, and the Warden arena with the descent beyond. Include the optional three-bell court, three-pool eel backwater, and amber wasp hive on separate side loops. Keep combat yards open. Give the arena a continuous dry floor and three shallow, traversable grooves. Keep stairs, doors, paths and bridges in their original places. Use worn warm slate, dark oak, verdigris bronze and restrained amber accents.

For 3D production, generate each approved item separately. The Godot blockout controls layout at 128 by 78 scene units, with 2 by 2 units per tile. Preserve moving parts as independent assets. Create props with solid readable silhouettes for an elevated game camera. Export each approved textured asset to GLB.
```

Для **Image to 3D** вырезать один объект с листа или приложить отдельно нарисованные виды того же объекта. Проверить, что силуэт повторяется между видами. Если нужен быстрый объёмный вид всей карты, можно попросить у агента одну декоративную диораму. Игровую версию собирать в Godot по черновым границам и отдельным модулям. [Text to 3D в Meshy Agent](https://help.meshy.ai/en/articles/9996858-how-to-use-meshy-text-to-3d) · [Требования к изображениям](https://help.meshy.ai/en/articles/9996860-how-to-use-meshy-image-to-3d) · [Multi-View](https://help.meshy.ai/en/articles/12634481-how-to-use-multi-view)

## Промты для отдельных моделей

Одна строка — один запрос. Размеры плиток и положение осей довести после импорта GLB. Для пола и опор сначала проверить стыки в масштабе сцены. Подвижные детали поставить на отдельные узлы и проверить вращение вместе с неподвижной рамой.

| Имя GLB | Вставить в Meshy |
|---|---|
| `slate-floor.glb` | One square medieval slate paving module with a level walkable top and perfectly straight, tileable edges. Large warm-gray stone flags with worn chisel marks, subtle seams, and muted brown dirt. Solid 2-by-2 footprint, no raised debris, no plants, no pedestal. Dark fantasy game prop. |
| `canal-wall.glb` | One straight masonry canal retaining-wall segment, dark wet slate, broad straight coping, simple vertical joints, visible low waterline stain. Flat aligned ends to join repeated modules. Moss in a few seams, no water or ground patch. |
| `root-entrance.glb` | One broad freestanding pointed abbey arch of weathered stone wrapped in thick old roots along its sides. Full clear opening and flat grounded feet. Small traces of green moss. No door leaf or floor platform. |
| `root-plug.glb` | One removable mass of thick intertwined dark roots, wedged into a low rectangular opening. Broad rope-like silhouettes with torn pale ends and silt stains. A standalone solid obstacle without masonry, water, or terrain. |
| `sluice-frame.glb` | One broad stone sluice frame with two vertical bronze guide rails, squared opening, paired chiseled buttresses and a clear central aperture. Verdigris on the rails and wet slate blocks. Include the fixed frame only, with no blade or attached bridge. |
| `sluice-blade.glb` | One upright rectangular bronze sluice blade, broad stepped bottom lip, two vertical edge runners, single heavy lifting lug at top. Muted green verdigris and abrasion along the sides. Blade only, no frame or rope. |
| `control-wheel.glb` | One five-spoke dark bronze valve handwheel with thick round outer rim and a clearly centered square axle socket. Worn warm edges and subtle verdigris. Wheel only, no axle or surrounding machine. |
| `cargo-crane.glb` | One anchored medieval timber jib crane, stout dark oak upright, broad slanted arm, iron straps and a readable winding drum. Its raised arm projects over dry ground. Solid base, no cargo basket, no dangling chain. |
| `resin-basket.glb` | One squat suspended freight basket with thick iron ribs, reinforced timber slats, a single hanging ring and large opaque golden amber resin chunks inside. No crane, no ground, no glows. |
| `freight-awning.glb` | One open-sided medieval freight awning bay, weathered timber uprights supporting a dark plank roof, plain iron joinery. Two clear ends that line up with additional bays. No goods, walls, or integrated floor. |
| `belfry-bell.glb` | One medieval bronze bell with broad thick rim, simple raised bands, aged green patina and top suspension loop. Visible hollow underside with a clean opening. Bell shell only, without clapper or frame. |
| `bell-clapper.glb` | One heavy bronze bell clapper, tapered shaft and a round worn strike head, thick mounting eye at the top. Dark metal with rubbed brass highlights. Separate solid part without rope or bell shell. |
| `fallen-bell.glb` | One ancient bell lying on its side, a cracked wide lip, clearly hollow dark interior, rubbed bronze and streaks of dark moss. The side touching the ground sits flat. No stone pedestal or surrounding terrain. |
| `healing-fruit.glb` | One forked dark marsh branch carrying three amber medicinal fruits, thick matte leaves and broad readable forms. Plant prop with no planter, glow particles or terrain. |
| `eel.glb` | One long slender pale river eel with rounded snout, continuous low dorsal fin, tapered tail and muted silver-green markings. Straight relaxed rest pose, single creature, no water or effects. |
| `root-screen.glb` | One breakable wall of tangled black woody roots across a shallow pool, broad rough interlocking strands, snapped tips and a low flat footprint. Standalone barrier without rocks, water or plants. |
| `pump-wheel.glb` | One large medieval vertical waterwheel, radial timber paddles, verdigris bronze rim and thick spoked axle hub. Readable silhouette from high angle. No support walls, water or second wheel. |
| `ferry-deck.glb` | One broad rectangular medieval ferry platform, dark oak planks with iron corner bands, low rails along its long sides, open level boarding edges at both short ends. No chains attached, no water, no separate dock. |
| `mooring-clasp.glb` | One heavy rusted iron mooring clasp fixed by a hinge and pin to a compact square stone pedestal. Thick C-shaped jaw clearly visible at game distance. No chain or ferry deck. |
| `hive-wall.glb` | One curved thick amber wasp comb panel, large uneven open hexagonal cells, rough dark root fibers around edges, opaque warm resin. One unified wall segment with a readable breakable silhouette. No swarm, terrain or emitted light. |
| `groove-floor.glb` | One square slate floor tile with one straight very shallow central drainage groove and broad level shoulders. The channel reaches both opposite edges to join repeated tiles. No steps, divider walls, metal bars, water, or protrusions. |
| `warden-blade.glb` | One monumental dark bronze floodgate blade with a scalloped crown, thick chisel-worn bottom edge, dark grooves and big lifting trunnions. Broad silhouette and strong weathering, no fixed frame, water or effects. |
| `counterweight-winch.glb` | One medieval winch mechanism on a stone bracket, thick horizontal drum, bronze ratchet and a chunky counterweight aligned beside it. Show clear readable parts, without hanging chain across open space. |
| `descent-portal.glb` | One freestanding ruined Gothic stair portal, slightly tapered stone sidewalls, worn amber lintel, wide doorway with steps descending below the threshold. No attached hall, door leaf or terrain patch. |
| `skrezhetnik.glb` | One squat four-legged fantasy river crustacean with a slate shell, one oversized verdigris crescent claw and pale amber soft plates at its rear. Neutral stance with four legs separated and claw held clear of the body. Entire body visible, no water, rubble or effects. |
| `bryzgun.glb` | One slender two-legged, two-armed semiaquatic fantasy demon with long bony shins, matte gray-green hide and one chalk-pale hanging throat pouch. Neutral relaxed A-pose with arms clear of sides, mouth closed, whole body visible. No projectile, water, or effects. |
