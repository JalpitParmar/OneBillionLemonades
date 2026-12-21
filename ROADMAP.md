# One Billion Lemonades · Development roadmap

[Game design](GDD.md) · [System connections](GAME_SYSTEMS.md)

**Status** — Phase 24 implemented and checked on Windows. Android hardware verification remains open. The numbered milestones below are the original design sequence. The implementation record at the end tracks the later development phases.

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
- **Scope** — The small automatic juicer and the Automatic Hopper Juicer share integrated storage and attachment logic. Each has two optional tank ports.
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

## Phase 24 · Automatic Hopper Juicer

- [x] Add a separately researched, purchased and placed hopper with timed processing, whole-fruit input, three upgrade categories and shared tank accounting.
- [x] Run the collector through a straight belt and both turns into the hopper. Verify manual glass stocking, manual filling, full-rack protection, carry to counter, customer payment, sales XP and the billion-sale display.
- [x] Test version 8 migration, mid-cycle loading, full storage, attachment upgrades, rack contents, paid sales and both juicers in one game.
- [x] Inspect the unbranded machine with the Mobile renderer on Windows. The model follows the written description. No reference image was present in the attachment.
- [ ] Verify phone readability, touch targets and sustained performance on Android hardware. Review the prototype economy and throughput.

## Phase 23 · Empty glass supply and corner conveyors

- [x] Add a researchable supplier using purchased 10-, 30- and 50-glass boxes. Test partial loading, manual dispensing, automatic delivery and supplier upgrades.
- [x] Add left and right quarter-turn pieces under conveyor research. Reuse the existing placement, queue and per-unit capacity upgrades.
- [x] Exercise a straight–left–right–straight line with simulated touch controls. Verify three capacity levels, saved cargo mid-turn, blocked output, manual pouring and single-glass replenishment.
- [x] Save and reload the supplier and its line. Pack and reattach a loaded corner. Inspect the running layout with the Mobile renderer on Windows.
- [ ] Check Android device performance and touch readability. Review prototype prices and dispensing rates.

## Phase 22 · Automatic collection and independent tank upgrades

- [x] Share finite pile stock between the player and collector. Add separate paid research, boxed purchase, pile-side placement, touch controls, pickup animation and storage and speed upgrades.
- [x] Feed conveyors of all three capacities. Test blocked and disconnected outputs, empty supply, packing and reconnection, and a manual pour followed by automatic refill.
- [x] Allow each physical tank to hold 8, 10 or 12 glasses. Test upgrading with juice present, mixing tank levels, loading a full machine and dispensing one glass.
- [x] Save remaining supply, collector inventory, pickup progress, activation and individual equipment tiers in version 7. Rebuild connections from saved placement and tank port links.
- [x] Run the Godot checks and inspect the line on Windows using the Mobile renderer.
- [ ] Check performance and touch readability on Android hardware. Review prototype economy, pickup speed and starting supply before release.

## Phase 21 · Attach-on juice tanks

- [x] Add research and repeat purchases for physical tanks. Reuse boxed delivery, rotation and the placement preview for the right and rear ports.
- [x] Expand usable storage and show levels on the juicer, tanks and garage upgrade screen. Preserve the shared total through manual fills and capacity upgrades.
- [x] Test two attachments, invalid placement, full storage, production resumption, safe packing by touch, reattachment, invalid links and version 5 migration.
- [x] Inspect the two-tank model using the Mobile renderer on Windows and run the earlier Godot regression checks.
- [ ] Verify performance, readability and touch controls on Android hardware.

## Phase 20 · Conveyor upgrades and save recovery

- [x] List previously owned belts even if the player has yet to research new purchases. Show the current and next levels, capacity, price and purchase feedback.
- [x] Preserve per-belt tiers and queues. Verify three simultaneous lemons, blocked transfers and refilling after unloading.
- [x] Correct small rotation errors in older saves. Check temporary recovery data, retain backup protection and verify committed saves.
- [x] Exercise Play, Save Game and Continue with Godot button input, including a failed write, missing data, corruption and recovery. Verify a loaded Level 3 belt and its tank connection across separate Windows processes.
- [ ] Verify storage behavior and controls on Android hardware.

## Phase 19 · Small automatic juicer and conveyor capacity

- [x] Separate paid research from purchases for both machines. Reuse deliveries, rotation, placement, packing and upgrades.
- [x] Process whole fruit into an integrated tank. Support motor and tank upgrades, manual glass stocking and manual dispensing.
- [x] Upgrade individual belts from one to three spaced lemons. Connect straight belts to trays and the juicer. Support either placement order for the juicer and belt.
- [x] Restore in-flight work, blocked queues, tank contents and per-unit upgrades. Preserve Phase 18 belt ownership and cargo while requiring research for further purchases.
- [x] Exercise the Phase 19 flow with simulated touch in Godot and run the earlier regression scripts. Inspect the line using the Mobile renderer on Windows.
- [ ] Verify touch targets, sustained performance and suspend/resume on Android hardware. No device or configured emulator was available.

The project currently defaults to Compatibility rendering. The Mobile rendering check used a command-line override. Automatic glass filling, automatic sales through belts, separate tanks, larger machines and robots are outside Phase 19.
