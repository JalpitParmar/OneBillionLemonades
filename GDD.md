# One Billion Lemonades · Game design document

[Development roadmap](ROADMAP.md) · [Game systems](GAME_SYSTEMS.md) · [Project instructions](AGENTS.md)

**Player goal** — Produce and sell 1,000,000,000 lemonades. The player starts by carrying fruit across a front yard and ends up managing a production line that supplies a street-side stand. A lemonade counts toward the goal when a customer buys it.

| Design constraint | Decision |
| --- | --- |
| Genre and perspective | First-person 3D business simulator |
| Primary platform | Android, landscape, designed for touch and low-end devices |
| Development and testing | PC with keyboard and mouse |
| Technology | Godot 4.8, GDScript, Mobile renderer |
| Visual style | Colorful, stylized low-poly 3D, with the supplied cat-in-grass image as the primary art reference |

## How to read this plan

**Confirmed** describes the intended game, even where development has yet to start. **Prototype** describes what exists in the repository. **TBD** marks a decision that needs discussion. **Proposed** marks a suggestion for review. The roadmap is a suggested development order. Each implementation step still needs approval.

The current brief uses **bucket** and **cup** in place of the older basket and glass wording in the [README](README.md). The README also mentions continuous customer arrivals and selling-price upgrades. Their inclusion and rules remain TBD.

### Prototype today

Players can collect fruit, prepare drinks manually, stock the stand and earn coins and XP from customer sales. The garage offers research, boxed equipment, glass supplies and per-machine upgrades. Straight and corner conveyors feed whole lemons to both automatic juicers. The hopper requires hand-stocked glasses. Its two attach-on tanks upgrade independently. Players still fill glasses and stock the stand by hand.

## Confirmed core loop

1. Gather whole lemons from the mountain in the front yard.
2. Carry them to the preparation table and turn the fruit into juice.
3. Fill cups, then place them on the street-side sales counter.
4. Customers buy the ready cups and pay automatically. Sales earn money and XP and move the player closer to the billion.
5. Use the garage to research technology and buy equipment. Improve the part of the business that is holding up sales.
6. Repeat with more carrying capacity, faster processing, larger storage and eventually automated delivery to the counter.

A full juice tank with an empty sales counter illustrates the management challenge. Faster juicing alone cannot help until filling or delivery catches up.

## World layout

| Place | Player activity | Relationship to the rest of the world |
| --- | --- | --- |
| Player's house | Recognize home and find the garage | Faces the front yard and street. Interior access beyond the garage is TBD. |
| Front yard | Gather fruit from the giant mountain | Connects the house to the stand. Leave room to approach the fruit and maneuver the shopping cart. |
| Preparation area | Cut, squeeze and pour | Needs a practical route between the pile and counter. Exact location and station arrangement are TBD. |
| Street outside the house | Stock the lemonade stand and see customers buy drinks | Keep the player side of the counter accessible while customers approach from the street. |
| House garage | Browse equipment, buy upgrades and use the research table | Keep the catalogue and research table visually distinct. |
| Progress board | Read total sold and remaining sales at a glance | Large and visible in the world. Exact placement is TBD. |

**Scary Cat Studio easter egg.** A cat roams the environment and can be petted. The player should be able to recognize and approach it in the grass. Its route, appearance details, petting gesture and response are TBD. No progression reward is specified.

## Manual production

Each row describes a distinct player action or customer action. The output of one step becomes the input to the next.

| Step | Action | Visible or recorded result |
| --- | --- | --- |
| 1. Collect | Stand close to the pile, aim at it and interact | Each successful press adds one whole lemon to the carried count. |
| 2. Deliver | Carry lemons by hand to the preparation table | Transferred fruit becomes available to cut. |
| 3. Cut | Cut a whole lemon on the table | The whole lemon becomes two halves. |
| 4. Squeeze | Use the hand-operated citrus juicer on both halves | Each squeezed half contributes juice and cannot be squeezed again. |
| 5. Collect juice | Catch the juicer output in a jar | The jar holds the extracted juice for pouring. |
| 6. Fill | Pour from the jar into a cup | A cup with the required fill becomes a finished lemonade. |
| 7. Stock | Put the finished cup on the sales counter | The cup is available for purchase. |
| 8. Sell | A customer buys the lemonade and pays automatically | The cup leaves stock. Money, XP and total sold update together. |

**TBD** — How fruit is set down, the cutting and squeezing gestures, juice yield, jar size, fill requirement, cup supply, partial pours and container handling. The two halves of a lemon do not establish a conversion between lemons and cups.

## Equipment and automation

### Collection

| Stage | Confirmed capability | TBD |
| --- | --- | --- |
| Hands | Pick up individual lemons and carry them to preparation | Final carrying limit and unloading interaction |
| Bucket | Unlock a larger carrying option after hands | Capacity and loading or unloading controls |
| Shopping cart | Load lemons and drag the cart | Capacity, steering, release and unloading controls |

### Juicing and storage

| Stage | Confirmed capability | TBD |
| --- | --- | --- |
| Manual citrus juicer | The player squeezes cut halves into a jar | Yield and action details |
| Small automatic juicer | Feed whole fruit by hand or belt into the press. Juice collects in the integrated tank. | Final economy and throughput |
| Automatic Hopper Juicer | Queue whole fruit, press one at a time and store juice internally. Manually fill a glass into the Ready Rack. | Final economy and throughput |
| Attach-on tanks | Each occupied port adds 8, 10 or 12 glasses according to the installed tank level. | Final capacity and pricing |

### Phase 19 prototype

Research and buying are separate actions at the garage. All costs and rates below are prototype values.

| Equipment | Research eligibility | Research cost and time | Purchase | Per-unit upgrades |
| --- | --- | --- | --- | --- |
| Small automatic juicer | Level 3 | 6 coins, 12 seconds | 20 coins | Tank holds 12, 16 or 20 glasses. Motor processes 12, 20 or 30 lemons per minute. |
| Conveyor | 8 paid sales | 8 coins, 15 seconds | 35 coins per belt | Levels 1, 2 and 3 carry one, two and three lemons respectively. |

The juicer accepts one whole lemon when the tank has room for its entire yield. Yield equals two manual halves. The moving gauge and display show stored juice. Stock empty glasses from an opened supply box. Interact with empty hands to spend one glass and one glassful of juice and carry the drink. A full tank blocks incoming fruit until space opens.

Align the belt arrows with another belt or the left inlet of the juicer. Belts also feed existing whole-lemon trays. Each belt waits for space at its entrance and keeps a queue when its exit is blocked. Connections are rebuilt from placement. Packing preserves cargo, juice, glasses and processing progress. Existing Phase 18 belts remain usable. New conveyor purchases require completed research. The Upgrades menu lists every owned belt, including belts acquired before paid research was introduced. Level 2 costs 10 coins and Level 3 costs 20 coins. Each purchase affects only the selected belt.

### Phase 24 Automatic Hopper Juicer

The hopper is a separate garage purchase alongside the small automatic juicer. After 12 paid sales, research costs 10 coins and takes 18 seconds. Purchase costs 45 coins. These values and the following upgrade tiers are provisional.

| Per-machine upgrade | Level 1 | Level 2 · 15 coins | Level 3 · 25 coins |
| --- | --- | --- | --- |
| Whole lemons per minute | 15 | 24 | 30 |
| Hopper slots, including the active fruit | 3 | 5 | 8 |
| Built-in storage in glasses | 16 | 20 | 24 |

Place whole lemons by hand or connect the collector through straight and corner belts to the left intake. The hopper queues fruit until full. Each completed timed cycle consumes one lemon for the same yield as the small juicer. Processing waits for room for the entire yield. A full hopper leaves incoming fruit on the last belt. Right and rear attachments add their individual 8-, 10- or 12-glass capacities to the shared juice total.

Carry an opened glass box to the hopper and stock it by hand. With empty hands, aim at the front outlet and interact once per drink. A successful pour uses one glass and one serving of juice and sends the drink to the original Manual Juice Table Ready Rack. If the rack is full, the glass and juice stay in the machine. Carry cups from that rack to the stand. The yard-facing counter sign shows stock and paid sales toward one billion. Only customer checkout adds a sale, coins and XP.

Version 9 saves retain the hopper queue, partial processing cycle, manual glass stock, juice and host-specific tank links. Earlier saves load without a hopper. Both juicers can coexist.

### Phase 23 glass supply and corner conveyors

Completing conveyor research unlocks the straight belt and both 90-degree turns. Each piece costs 35 coins and has its own one-, two- or three-item capacity. The green drive marks the entrance. Align the output arrow with the next input and rotate before confirming placement. A segment carries one type of cargo at a time. Its queue must empty before it accepts the other type.

Buy boxes of 10, 30 or 50 glasses for 5, 13 or 20 coins. Open a box and stock glasses directly at the juicer or table. At the hopper, tap **Fill Glass** with empty hands. Aim at the upper cabinet for **Take Glass**. A full Ready Rack allows pickup anywhere on the machine.

### Phase 22 collection and delivery

The pile has one finite supply shared by hand pickup, carriers and the automatic collector. The configurable prototype default is 1,000,000,000 whole lemons. Saves before version 7 start with this allocation because they recorded no remaining supply. There is no automatic replenishment. The mountain remains a static visual model.

After 10 paid sales, research the collector for 8 coins and 15 seconds, then buy it for 35 coins. Open its box near the pile edge, face the output arrow away from the fruit and confirm the green preview. Align the first conveyor with the output. Tap the collector with empty hands to start or stop pickup and delivery. Hold to pack. Side displays show pickup state, storage and belt availability.

The grabber takes one lemon when it finishes a cycle. A full bin or empty pile stops pickup. A missing, disabled or blocked belt leaves lemons in the bin. The collector can deliver stored lemons after the pile runs out. The player still fills glasses and stocks the stand.

| Upgrade | Level 1 | Level 2 | Level 3 |
| --- | --- | --- | --- |
| Pickup rate per minute | 10 | 15 | 20 |
| Stored whole lemons | 3 | 5 | 8 |
| Each attach-on tank in glasses | 8 | 10 | 12 |

Level 2 costs 10 coins and level 3 costs 20 coins for each upgrade. Collector tuning and prices are provisional. The combined juice limit adds the integrated capacity and each attached tank once. Upgrading preserves the shared juice total. Gauges follow the existing fill order. With the base 12-glass reservoir, a 10-glass and a 12-glass attachment hold 34 glasses in total.

### Phase 21 attach-on tanks

At six paid sales the garage offers tank research for five coins and ten seconds. After completion, each boxed tank costs 25 coins. The following table shows level 1 tanks.

Open the box near the small automatic juicer. Align the tank coupling with a free brass socket on the right or rear, rotate as needed and confirm **Attach** when the footprint turns green. A blocked or misaligned tank stays in preview. The juicer screen and its Upgrades details show the current juice, total capacity, tank count and added capacity.

| Integrated capacity | One attached | Two attached |
| --- | --- | --- |
| 12 glasses | 20 | 28 |
| 16 glasses | 24 | 32 |
| 20 glasses | 28 | 36 |

The juicer keeps one integer juice total. Gauges fill in order from the built-in reservoir to the right tank and then the rear tank, skipping unused ports. Manual fills draw down the last occupied tank first. An integrated capacity upgrade redistributes the displayed levels without changing the juice total.

Hold the interaction button with empty hands to pack an empty tank while the press is idle. Drain occupied tanks by filling glasses first. Pack both attachments before moving the juicer. Version 6 saves retain the port-to-equipment links and shared total. Earlier juicers load with no attachments.

### Phase 20 save recovery

Continue restores the selected validated save. When an older build left a valid, newer temporary snapshot with at least as many sales as the current slot, the menu shows the recovered sales count. Save Game writes to a separate staging file, verifies its checksum and contents, and verifies the committed slot before showing success. Small rotation errors from long play sessions are corrected when loading. Corrupt or unsupported saves are protected from replacement.

### Longer-term production line

Automatic picking machines collect items. Conveyor belts move them between compatible stations. Automatic lemon processing prepares fruit, automatic juicers extract juice, and automatic fillers produce finished cups. Robots transport the filled cups and place them on the same sales counter the player uses.

Customers still complete the sales. A robot stocking a cup earns no sale credit. Exact routes, equipment placement, supported connections, handoffs and behavior when a destination is full are TBD.

## Garage and business progression

- **Upgrade shop.** Browse a visual catalogue of equipment, see what each item improves and purchase available upgrades with money from sales. Show recognizable models or illustrations so the player can relate an entry to a physical machine.
- **Research table.** Unlock new technology. Research requirements and the relationship between research, sales milestones and player levels are TBD.
- **Business growth.** Sales award money and XP. Machine access depends on sales milestones or player levels. The exact rule for each machine is TBD. Upgrades improve carrying capacity, production speed, storage and sales capacity.
- **Progress board.** Show cumulative lemonades sold and the number still needed. Remaining sales equal 1,000,000,000 minus total sold, with a lower bound of zero. Spending money never reverses progress. What happens after the goal is reached is TBD.

All prices, starting funds, XP awards, level thresholds, capacities, processing times, customer demand and other tuning values are TBD.

## Optional mini-games

Roulette and Jackpot use fictional in-game currency only. Both are optional and separate from production. The player can pursue the sales goal without playing either.

| Applies to both games | Confirmed choices |
| --- | --- |
| Bet amounts | 1, 10, 100 or 1,000 units of in-game currency |
| Possible results | 0.5×, 1×, 2× or a golden lemon worth 5× |

The golden lemon represents a reward multiplier. It does not count as harvested fruit or a sale. Game-specific presentation, access location, odds, whether a multiplier includes the stake, and treatment of fractional results are TBD. In particular, decide how a stake of 1 with a 0.5× result is recorded before implementing payouts.

## UI and controls

| Intent | Android | PC testing |
| --- | --- | --- |
| Move | Bottom-left virtual joystick | WASD |
| Look | Drag on the right side outside the action button | Mouse movement |
| Interact | Tap **INTERACT** on the right | Press **E** |
| Release or recapture mouse | Not applicable | Escape or left click |

**Existing behavior to preserve.** The camera stays at eye height with limited vertical rotation. The center aiming dot gains a ring when the pile is in reach and targeted. The carried count stays visible, and one held model represents the lemons in hand. Each touch keeps its original role until release. A swipe crossing the button must never trigger a pickup.

**Planned UI.** Keep the work area visible in first person. Make the current target, held item and next action readable on a phone. Keep the large sales board distinct from the carried-fruit counter. The garage needs a clean visual catalogue and readable research requirements. The layout of money, XP, station status and mini-game screens is TBD.

## Art direction

The supplied image of a dark cat in sunlit grass sets the visual target for the whole game. Aim for a bright, welcoming outdoor scene with vivid foreground shapes, warm highlights and quieter, cooler distance. Use stylized shapes and broad areas of color. Avoid photorealism.

| Reference quality | Application to One Billion Lemonades |
| --- | --- |
| Lime tips over deep green grass | Group blades into angular clumps with varied greens. Keep clear ground around paths, fruit and interaction points. |
| Golden sunlight, soft shade and pale aqua distance | Separate nearby objects from the background through value and color. Keep the foreground sharp and easy to read. |
| Rounded tree masses and simplified terrain | Use broad, faceted canopies, simple trunks and uncluttered house and garage silhouettes. |
| Dark cat with bright eyes and a warm collar | Use strong contrast and a small accent so the cat reads against the grass. Final markings and accessories are TBD. |
| A clear focal subject | Make yellow fruit, the striped stand and clear juice containers easy to spot. Give machines distinct input openings, outlets, tank bodies, belts and robot arms that reveal their functions. |

Carry the same palette into the equipment catalogue. Give each model room to read at phone size, with concise names and clear purchase or unlock information. The reference guides color, shape, light and depth. Its version text and exact composition are outside the game UI design.

## Mobile performance requirements

- Retain the Mobile renderer and prioritize smooth movement, camera response and touch input on low-end Android hardware.
- Keep geometry and materials simple. Reuse meshes, batch repeated scenery and retain instancing for the lemon mountain. Use sparse grass clumps close to the player and larger color shapes farther away.
- Keep collision simpler than the visuals. Avoid simulating every decorative lemon or blade of grass. Preserve the impression of depth without depending on expensive blur, shadows or post-processing.
- Check the busiest production line, customer traffic, vegetation and open catalogue on representative phones. Measure frame time, memory, heat over sustained play and touch responsiveness. PC tests alone cannot establish Android performance.
- Target devices, performance budgets, quality settings and test durations are TBD.

## Decisions to resolve first

1. Where does preparation sit, and how does the player transfer and cut carried lemons on a touchscreen?
2. What final hand limit and starting pile supply best fit progression?
3. How much juice comes from a half, how is a cup supplied, and what happens to a partial pour?
4. Which sales, research or level conditions open the first upgrades?
5. Which progress must survive closing the game? Save scope and behavior are TBD.

See [system interfaces and outstanding decisions](GAME_SYSTEMS.md) for the effects of these choices and the [roadmap](ROADMAP.md) for when they are needed.
