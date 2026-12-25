# Trigger Vetting

Proves that a description's wording gets the skill invoked by a person or by an agent. Run it for every new skill and every time a description changes. Character count proves nothing either way.

## Method

1. **Write the prompts blind.** Spawn one Sonnet agent that sees only each skill's name, a one-line scope and the list of neighbouring skill names. It must not read any description, or it will echo the wording and the test passes for free. Per skill:
   - 4 **human** prompts: short, symptom-first, sometimes sloppy, including pasted errors. At least one omits the product name.
   - 4 **agent** prompts: how an agent phrases its own next step, or repo evidence such as a config file it found.
   - 3 **near-misses** that one other existing skill clearly owns, labelled with that `plugin:skill`.
2. **Build the inputs.** One file with `plugin:skill: description` for every skill in the marketplace, not only the plugin under test. One file with the shuffled prompts and random ids. Never put expected answers where a router can read them.
3. **Route with two fresh agents**, one Sonnet and one Haiku. Each reads both files, picks one skill or `none` per prompt from the descriptions alone, and writes JSON to disk. No grep and no scripted matching.
4. **Score in code.** A positive passes when it lands on the skill under test. A near-miss passes when it lands on its labelled owner. Review a near-miss that lands on a third skill by hand: it is a fault of the skill under test only if that skill took it.
5. **Fix and retest.** Reword the description for each miss. The usual causes are a task the description never mentions, or a `Do NOT use` clause so broad that it sends the skill's own work away. Retest that skill's prompts, plus a few new ones around the miss, with both models. Repeat until clean.
6. **Trim last.** Remove any phrase whose absence does not change the result, then retest.
7. **Keep the evidence.** Add one human positive, one agent positive and one near-miss to the plugin's `evals/trigger-evals.json`, preferring prompts that failed at some point.

## Limits

This is a routing test: a model reads the descriptions and names a skill. It does not exercise the live Skill tool, installed-plugin filtering or the client's listing budget. Where `claude -p` is signed in with the plugins installed, also run the prompts there and check which skill was invoked. Report which of the two you ran.

## Sources

Derived from this repository's trigger-vetting run of 2026-12-24; no external documents fetched.

Fetched: 2026-12-24
