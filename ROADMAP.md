# One Billion Lemonades · Development roadmap

[Game design](GDD.md) · [System connections](GAME_SYSTEMS.md)

**Status** — Planning. Gameplay development is paused. This is a proposed sequence for the confirmed design. Each phase can be split into small, separately approved changes. Listing a phase here does not authorize its implementation.

The first milestone is a customer paying for a cup the player made by hand. The next is a player buying equipment that improves production. The long-term milestone is an automated business whose sales can reach 1,000,000,000.

## How to use the roadmap

- **Dependencies** identify the earlier work and decisions needed to start a phase. Resolve relevant TBDs before relying on them.
- **Tests** are future verification tasks. A completion criterion describes observable behavior. It does not claim a test has already passed.
- **Every phase** should preserve existing controls, scene loading, collisions and earlier gameplay. Check the changed path in Godot 4.8 with the Mobile renderer, review errors and warnings, and compare touch behavior with PC controls.
- **Android checks** start with the baseline and continue as scenes grow. Exercise simultaneous touches, different landscape aspect ratios, focus loss and resume. Record device, build, frame time, memory and input behavior. Hardware and acceptance budgets are TBD.
- All balancing values and development dates remain TBD. Phase numbers indicate sequence only.

## Phase 0 · Establish the playable baseline

**Status** — Existing prototype. Physical Android verification remains open.

- **Dependencies** — Existing Godot project and agreement on representative Android hardware.
- **Scope** — Record the initial view, player movement, aiming, joystick, stand and instanced lemon pile. Document the existing hand pickup and its unlimited prototype count.
- **Tests** — Walk to both objects, aim toward and away from the pile, try interacting from outside reach, hold and repeat the key, swipe across the button and move while interacting.
- **Complete when** — Each deliberate, valid press adds one lemon. Invalid attempts add none. The held model and count agree, and the controls remain independent on the target devices.

## Phase 1 · Lay out the home and stand

- **Dependencies** — Phase 0. Decide where preparation will fit and how the player will travel between stations.
- **Scope** — Establish the house, front yard, giant pile, street-side stand and accessible garage. Reserve space for the preparation table, shop, research table, progress board and future equipment. Review a small outdoor area against the cat-in-grass reference before expanding the scenery.
- **Tests** — Walk every route in first person. Check pile targeting, sightlines, grass height, counter access, garage entry and prospective cart clearance. Compare the scene's performance with Phase 0.
- **Complete when** — The player can identify and reach each location. Outdoor colors and shapes match the agreed direction, and scenery leaves interaction points visible.

## Phase 2 · Deliver and cut lemons

- **Dependencies** — Phases 0–1. Agree on the table interaction, hand capacity, pile supply and handling of unfinished work.
- **Scope** — Transfer collected whole lemons to the preparation table. Introduce the cutting action and two usable halves per whole lemon. Update the carried count and held model.
- **Tests** — Try an empty hand, a blocked transfer, repeated presses and leaving the table mid-action. Compare hand and table counts before and after each attempt.
- **Complete when** — A delivered lemon leaves the hand once. Each successful cut consumes one whole lemon and creates exactly two halves. An invalid action cannot create or lose fruit.

## Phase 3 · Manually juice, pour and stock

- **Dependencies** — Phase 2. Decide the squeezing gesture, juice unit, yield, jar capacity, cup supply, fill requirement, partial-pour rules and available counter space.
- **Scope** — Use the hand juicer on both halves, collect juice in a jar, pour it into a cup and place the finished drink on the stand.
- **Tests** — Try a used half, missing or full jar, insufficient juice, interrupted pour, incomplete cup and full counter. Reconcile extracted, stored and poured juice.
- **Complete when** — The player can make and stock lemonade from hand-collected fruit. Transfers preserve quantities, and stocking a cup grants no sale, money or XP.

## Phase 4 · Complete the first sale

- **Dependencies** — Phase 3. Decide customer arrival behavior, payment rules, selling price and XP awards.
- **Scope** — Customers approach, buy a ready cup and pay automatically. Track money, sales XP and total sold. Add the large sold-and-remaining progress board.
- **Tests** — Run the entire manual loop. Test an empty stand and competing buyers for the last cup. Use test totals below, at and beyond the billion goal to check the display without simulating a billion purchases.
- **Complete when** — A completed purchase removes the sold cup and awards the correct money, XP and sale credit exactly once. Remaining sales never go below zero.

## Phase 5 · Open the garage and improve carrying

- **Dependencies** — Phase 4. Choose how milestones, levels and research combine, how equipment is obtained and which progress should persist between sessions.
- **Scope** — Build the visual shop catalogue and research table. Establish unlock and purchase rules. Introduce the bucket first, then the shopping cart with loading, dragging and unloading.
- **Tests** — Check locked and unaffordable purchases, repeated taps, correct deductions, capacity boundaries and unloading at the table. Drag the cart along the yard route while looking around.
- **Complete when** — Players can understand requirements, obtain the approved upgrades in order and transfer larger loads without duplicating fruit. Spending money leaves XP and lifetime sales unchanged.

## Phase 6 · Introduce powered juicing and storage

- **Dependencies** — Phases 3 and 5. Confirm each machine's accepted input, outputs, placement, rates, storage limits and rules for a blocked outlet.
- **Scope** — Introduce the small top-fed automatic juicer with jar outlet, then the larger machine with internal storage, then juice tanks. Connect them to the shop and research progression.
- **Tests** — Supply supported and unsupported inputs. Remove or fill an output container, interrupt processing, resume after a blockage and compare stored quantities at each step.
- **Complete when** — Each machine performs its approved conversion and releases juice only to a valid destination. The player can still finish, stock and sell cups manually.

## Phase 7 · Automate production and counter delivery

- **Dependencies** — Phases 4–6. Agree on belt routes, automatic processing boundaries, cup supply, robot handoffs and sales capacity upgrades.
- **Scope** — Add picking machines, conveyors, automatic lemon processing, automatic juice production, cup filling and robot delivery in that order. Test each connection before extending the line. Include approved improvements to sales capacity.
- **Tests** — Run a complete line. Block the counter, fill storage, interrupt incoming fruit and resume. Test simultaneous manual and robotic placement at the last counter space. Profile the busiest approved layout on Android.
- **Complete when** — Fruit can reach the counter as finished cups without manual handling along the automated route. Transfers remain consistent when blocked, and only customer purchases credit sales.

## Phase 8 · Add the roaming studio cat

- **Dependencies** — Phases 1–2 for the world and interactions. This can be scheduled independently of machine progression.
- **Scope** — Add the roaming, pettable Scary Cat Studio cat. Confirm appearance, movement area and the visible response to petting.
- **Tests** — Approach and pet the cat in grass, beside equipment and near a customer path. Check that the intended target receives the interaction and movement stays responsive.
- **Complete when** — The cat is recognizable and approachable. Petting never takes a lemon, triggers a machine or changes a sale.

## Phase 9 · Add optional Roulette and Jackpot

- **Dependencies** — Phase 4 for the currency balance. Decide odds, payout interpretation, fractional handling, access and presentation separately for each game.
- **Scope** — Implement and verify each optional game independently. Use only fictional in-game currency and the stakes and results in the [GDD](GDD.md).
- **Tests** — Exercise every listed stake against every result in both games with controlled outcomes. Include insufficient funds, repeated input, interrupted rounds and the smallest stake with a half multiplier.
- **Complete when** — Each accepted bet settles once under the approved rules. A golden lemon awards the specified multiplier. Neither game changes fruit, XP or sales, and skipping both leaves the business progression accessible.

## Phase 10 · Validate the full game on Android

- **Dependencies** — All approved features above. Agree on the target devices, performance budgets, long-session expectations, save behavior and billion-goal behavior.
- **Scope** — Review art consistency, phone readability, progression, late-game load and the transition from manual work to automated selling. Resolve issues discovered in earlier device checks.
- **Tests** — Play from initial collection through a paid sale and an upgrade. Exercise mature production with customers and robots, background and resume the app, verify approved persistence behavior and check the goal boundary with accelerated test data.
- **Complete when** — The approved progression can be followed without the optional games. Totals reconcile at scale, the goal is displayed correctly, and recorded device results meet the agreed responsiveness, stability and visual requirements.

## Next decision

Before approving more gameplay, settle the preparation table's position and the gesture for moving a lemon from the hand to the table. These choices affect the yard layout, interaction targeting and the first change to the carried count.
