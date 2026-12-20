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

The player can walk on a green plane, look around, approach the wooden stand and collect lemons from the adjacent mountain. The counter in the HUD tracks carried fruit. A lemon appears in view after the first pickup. The pile stays visually full and the current hand count has no enforced limit.

The stand's display cups are decorative. Preparation, sales, money, XP, upgrades and automation are still planned. The open plane is a test space for the future neighborhood.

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
| Small automatic juicer | Load the top input. An outlet feeds a jar. | Whole fruit versus halves, throughput and jar replacement |
| Larger juicing machine | Process more fruit and store juice internally | Input form, processing rate, capacity and output connection |
| Juice storage tanks | Hold juice beyond the machine's internal storage | Connections, capacity and transfer rules |

### Automated production line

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
2. What final hand limit makes the bucket useful, and does the pile remain unlimited?
3. How much juice comes from a half, how is a cup supplied, and what happens to a partial pour?
4. Which sales, research or level conditions open the first upgrades?
5. Which progress must survive closing the game? Save scope and behavior are TBD.

See [system interfaces and outstanding decisions](GAME_SYSTEMS.md) for the effects of these choices and the [roadmap](ROADMAP.md) for when they are needed.
