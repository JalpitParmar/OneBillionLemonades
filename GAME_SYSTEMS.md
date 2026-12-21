# One Billion Lemonades · Game systems

[Game design](GDD.md) · [Development roadmap](ROADMAP.md)

This document connects the confirmed gameplay rules to the existing prototype. The ownership and communication patterns below are **proposals** for future development. They describe responsibilities, not a requirement to create a separate script, singleton or framework for every row.

## System map

The sales counter connects three parts of the game. Fruit moves through production, completed purchases drive business growth, and equipment changes how much work can be done.

```text
Manual production
  Pile → hands → preparation table → two halves per whole lemon
  Halves → manual juicer → juice in a jar → filled cup → sales counter

Customer purchase
  Sales counter → sold cup → payment + sales XP + lifetime sales
  Lifetime sales → progress board → remaining sales to one billion

Business growth
  Milestones, levels and research → availability rules (TBD)
  Eligible equipment + money → garage purchase → improved operations
```

**Confirmed alternatives as the business grows**

- Hands → bucket → draggable shopping cart changes how fruit reaches preparation.
- Picking machines and conveyors can take over moving items. Automatic processing can take over preparing lemons.
- A small juicer feeds a jar. A larger juicer holds juice internally. Tanks expand storage. Automatic filling turns available juice into finished cups.
- Robots put finished cups on the same sales counter used by the player.
- Roulette and Jackpot connect to fictional currency. The roaming cat connects to exploration and petting. Neither is a required step in production.

## Existing implementation

The Godot project lives under [new-game-project](new-game-project/). These links point to the current starting points for later work.

| Existing file | Current responsibility | Boundary to preserve |
| --- | --- | --- |
| [project.godot](new-game-project/project.godot) and [main scene](new-game-project/scenes/main/main.tscn) | Select the Mobile renderer, launch the scene and connect the player to the mountain | Keep landscape controls and the current scene playable as locations are added. |
| [Player scene](new-game-project/scenes/player/player.tscn) and [player script](new-game-project/scripts/player/player.gd) | Move a CharacterBody3D, aim from the camera, validate range, count carried lemons and display a held model | The current interaction targets the pile specifically. Future stations need a way to select the intended target. |
| [Mobile controls](new-game-project/ui/mobile_controls.gd) | Track joystick, swipe and button touches separately. Emit interaction requests and show the count and aiming feedback. | The HUD reflects the carried count. It should never award fruit by itself. |
| [Mountain scene](new-game-project/scenes/environment/lemon_mountain.tscn) and [mountain script](new-game-project/scripts/environment/lemon_mountain.gd) | Supply the collection target, base radius, shared meshes and instanced pile | The walking collider and aiming target serve different purposes. Rendered lemons do not currently represent a finite inventory. |
| [Stand scene](new-game-project/scenes/environment/lemonade_stand.tscn) and [stand script](new-game-project/scripts/environment/lemonade_stand.gd) | Draw the wooden stall, canopy, sign and decorative cups, with counter collision | Only future gameplay stock should be available to buyers. Decorative geometry cannot be sold. |

**Current pickup path.** E and the touch button request the same action. The player checks distance and the camera's first eligible hit, then updates `lemon_count`, the HUD and the held mesh. The number of visible meshes does not determine the player's count.

## Confirmed resource rules

| Resource | Enters the system through | Moves or changes through | Leaves that state when |
| --- | --- | --- | --- |
| Whole lemon | Successful collection | Hands, bucket, cart or automatic handling | Cut into halves or accepted by an approved automatic process |
| Lemon halves | Two from each whole lemon cut | Preparation and squeezing | Each half yields juice once |
| Juice | Manual or automatic extraction | Jar, internal machine storage, tank or cup filling | Transferred to another holder or incorporated into a finished cup |
| Finished cup | Approved fill requirement met | Player or robot delivery to the counter | Purchased by a customer |
| Money | Automatic payment and optional mini-game results | Garage spending and optional bets | A purchase or stake is charged |
| XP | Lemonade sales only | Contributes to player progression | Level conversion and thresholds are TBD |
| Total sold | Completed customer purchases | Board and sales-based unlock checks | Cumulative progress is independent of spending |
| Technology and equipment | Research, progression and purchases | Access to improved production or sales capacity | Placement, replacement and ownership rules are TBD |

A collected lemon is not a sold lemonade. Fruit and halves are counted items. Juice needs a consistent quantity unit. Cups are discrete sale units. Yield and fill requirements are TBD, so there is no assumed ratio of lemons to sales.

## Proposed communication between systems

Keep the source of each number unambiguous. A system that accepts a change updates its own state and then informs its consumers. A direct call or a Godot signal is sufficient where practical.

| From | To | Information or request | What must be checked |
| --- | --- | --- | --- |
| PC input or mobile controls | Player interaction | Intent to interact, camera aim and current target | Reach, visibility and one action per press. A swipe retains its original role. |
| Player interaction | Pile, preparation, equipment, counter, garage or cat | Request the action for the selected object | Only one eligible target should respond. |
| Pile and carrier | Preparation table | Number of whole lemons accepted | Remove only accepted fruit from the carrier. Refresh count and held view. |
| Cutting station | Manual juicer | Available halves | A cut consumes a whole lemon. A used half cannot produce more juice. |
| Juicer | Jar, internal storage or tank | Amount extracted and destination space | Resolve missing or full storage before committing a transfer. |
| Juice holder | Manual pour or automatic filler | Available juice, accepted quantity and cup fill state | A cup becomes saleable only when the fill rule is met. |
| Picker, conveyor or robot | Next station or counter | Item type, quantity and acceptance | The source retains responsibility until the destination accepts the item. |
| Player or robot | Sales counter | Finished cup offered for placement | Verify space. Both delivery methods use the same stock rule. |
| Customer and counter | Sale handling | Accepted purchase of available stock | A cup may be claimed and sold only once. |
| Sale handling | Money, XP and sales records | Payment, XP award and sold quantity | Apply all credits once for a completed sale. |
| Sales and XP records | Board, level and unlock checks | Lifetime sold, remaining goal and progression state | Recalculate from the recorded totals. Never infer sales from the wallet. |
| Research and progression | Shop catalogue | Available technology and unmet requirements | Use the approved research, milestone and level rules. |
| Shop and money balance | Equipment ownership | Selected item, eligibility, price and purchase result | Verify requirements and funds before delivery and deduction. |
| Equipment | Carrier, production, storage or counter | Approved change to capacity, speed or supported process | Apply the correct upgrade without losing existing stock. |
| Optional mini-game | Money balance | Stake, accepted round and result | Settle once, without a sale, XP gain or harvested lemon. |
| Any changed gameplay state | Relevant UI | Confirmed count, status or availability | Read from the owning system. Never let a display write back a second reward. |

## Proposed rules for handoffs

### A lemon becomes juice

1. The player targets the table while carrying fruit. The table reports how many whole lemons it can accept. Only that quantity leaves the hand.
2. When cutting succeeds, the table consumes one whole lemon and exposes two halves. Repeating the action on an empty spot produces nothing.
3. Each half can be processed once. Track the juice from each successful extraction. The amount per half is TBD.
4. A pour transfers the same quantity out of the jar and into the cup. The receiving container can accept only its available space. The final policy for partial pours is TBD.
5. Once a drink meets its fill requirement, player or robot delivery may add it to counter stock. Production ends here. The business receives credit only after the sale.

**Checks for a future build** — When the last carried fruit is handed over, the held lemon should disappear and the count should agree. Moving juice from a jar to a tank must not also create newly extracted juice. A tap on an invalid target should leave all quantities unchanged.

### A cup becomes a sale

A customer claims available finished stock. At completion, remove the purchased cup, award the approved payment and XP, and increase total sold by the quantity sold. The board then displays the new total and the remaining goal.

- **Remaining** = max(0, 1,000,000,000 − total sold).
- If two customers reach the last cup, only the successful purchase earns credit.
- Filling a cup, delivering it twice, refreshing the board, unlocking equipment or settling a bet must never award a second sale.
- Spending all available money leaves the sales total and earned progression intact.

### Equipment changes the route

| Equipment | Input | Output or effect | Decision still needed |
| --- | --- | --- | --- |
| Bucket and cart | Collected whole fruit | Larger loads delivered to preparation | Limits, loading, unloading and cart control |
| Pickers and conveyor belts | Compatible items at a source | Items offered to a destination | Allowed items and routing |
| Automatic lemon processing | Whole fruit | Prepared input for juicing | Where cutting occurs and what feeds each juicer |
| Small automatic juicer | Top-fed fruit input | Juice through the outlet to a jar | Accepted form of fruit and missing-jar handling |
| Larger juicer and tanks | Fruit at the machine, juice at storage | Higher processing capacity and stored juice | Connections, capacity and overflow policy |
| Automatic filler | Juice and an available cup | Finished lemonade | Cup source, fill amount and partial fills |
| Delivery robot | Finished cup | Saleable stock on the counter | Routing and behavior at a full counter |

**Proposed blocked-flow behavior.** When the counter is full, the robot waits with its cup. If the robot cannot accept another cup, filling pauses when its available output space is used. Production resumes when space becomes available. This is a proposal for avoiding lost or duplicated items. The exact behavior needs approval.

### Garage and optional activities

A technology unlock, a purchase and active equipment are distinct states. The catalogue should explain what is locked, what can be bought and what is already owned. Which items require research, a sales milestone, a level or a combination remains TBD.

Roulette and Jackpot use only fictional currency. The allowed stakes are **1, 10, 100 and 1,000**. Results are **0.5×, 1×, 2× and the golden lemon at 5×**. Agree on gross versus net payouts, fractional currency, interrupted rounds and odds before implementing the balance change. The golden lemon is a payout outcome, separate from fruit inventory.

Petting the roaming cat uses world interaction. It must not trigger a nearby production action. The cat's response is TBD.

## Boundaries for future implementation

- Keep quantities separate from visuals. A single held model can represent many carried lemons. A full-looking pile does not decide whether supply is limited.
- Prefer lightweight counts for off-screen storage and reuse visible models for repeated equipment or products. Profile before adding more simulation detail.
- Keep hand-operated and automated actions subject to the same inventory and sale rules. A blocked destination should never silently create or delete stock.
- Persistence is TBD. If approved, decide which quantities, earnings, unlocks, machine contents and unfinished transfers must be restored together. Test that resuming cannot replay a paid sale or settled bet.
- Prices, capacities, yields, processing times, XP awards, unlock thresholds, probabilities and hardware budgets are TBD. See the [phase dependencies](ROADMAP.md) for when these choices affect implementation.
