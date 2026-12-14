// Every text key used in the code exists in English, and English and German define the same keys,
// including the verdict rules under L.V.
const fs = require('fs');
const path = require('path');

const dir = process.argv[2];

// Keys of a nested table such as L.V or L.RULE_SHORT (one entry per indented line)
function blockKeys(code, name) {
    const start = code.indexOf(`L.${name} = {`);
    if (start < 0) return new Set();
    const end = code.indexOf('\n}\n', start);
    const body = code.slice(start, end);
    return new Set([...body.matchAll(/^\t([A-Z][A-Z0-9_]*) = /gm)].map((m) => m[1]));
}

function readLocale(name) {
    const code = fs.readFileSync(path.join(dir, 'Locales', name + '.lua'), 'utf8');
    const keys = new Set([...code.matchAll(/^L\.([A-Z][A-Z0-9_]*) = /gm)].map((m) => m[1]));
    return {
        keys, rules: blockKeys(code, 'V'), shorts: blockKeys(code, 'RULE_SHORT'), quips: blockKeys(code, 'PULL_QUIPS'), tips: tipKeys(code),
        envCause: blockKeys(code, 'ENV_CAUSE'), envQuips: blockKeys(code, 'ENV_QUIPS'),
    };
}

// "kite.WARRIOR", "many.DEFAULT", ... of L.DEF_TIPS (situation blocks, one class per line)
function tipKeys(code) {
    const start = code.indexOf('L.DEF_TIPS = {');
    if (start < 0) return new Set();
    const body = code.slice(start, code.indexOf('\n}\n', start));
    const out = new Set();
    let situation = null;
    for (const line of body.split('\n')) {
        const s = line.match(/^\t([a-z]+) = \{/);
        if (s) { situation = s[1]; continue; }
        const c = line.match(/^\t\t([A-Z]+) = /);
        if (c && situation) out.add(`${situation}.${c[1]}`);
    }
    return out;
}

const en = readLocale('enUS');
const de = readLocale('deDE');
let failed = 0;
for (const key of en.keys) if (!de.keys.has(key)) { console.log(`missing in deDE: ${key}`); failed++; }
for (const key of de.keys) if (!en.keys.has(key)) { console.log(`missing in enUS: ${key}`); failed++; }
for (const rule of en.rules) if (!de.rules.has(rule)) { console.log(`verdict missing in deDE: ${rule}`); failed++; }
for (const rule of de.rules) if (!en.rules.has(rule)) { console.log(`verdict missing in enUS: ${rule}`); failed++; }
for (const rule of en.shorts) if (!de.shorts.has(rule)) { console.log(`short rule missing in deDE: ${rule}`); failed++; }
for (const rule of de.shorts) if (!en.shorts.has(rule)) { console.log(`short rule missing in enUS: ${rule}`); failed++; }
for (const cls of en.quips) if (!de.quips.has(cls)) { console.log(`pull quips missing in deDE: ${cls}`); failed++; }
for (const cls of de.quips) if (!en.quips.has(cls)) { console.log(`pull quips missing in enUS: ${cls}`); failed++; }
if (!en.quips.has('DEFAULT')) { console.log('pull quips need a DEFAULT entry'); failed++; }
for (const k of en.tips) if (!de.tips.has(k)) { console.log(`defense tip missing in deDE: ${k}`); failed++; }
for (const k of de.tips) if (!en.tips.has(k)) { console.log(`defense tip missing in enUS: ${k}`); failed++; }
for (const block of ['envCause', 'envQuips']) {
    for (const k of en[block]) if (!de[block].has(k)) { console.log(`${block} missing in deDE: ${k}`); failed++; }
    for (const k of de[block]) if (!en[block].has(k)) { console.log(`${block} missing in enUS: ${k}`); failed++; }
    if (!en[block].has('DEFAULT')) { console.log(`${block} needs a DEFAULT entry`); failed++; }
}
for (const k of en.envCause) if (!en.envQuips.has(k)) { console.log(`environment cause without quips: ${k}`); failed++; }
for (const situation of ['kite', 'many', 'burst', 'caster']) {
    if (!en.tips.has(`${situation}.DEFAULT`)) { console.log(`defense tips need ${situation}.DEFAULT`); failed++; }
}

function luaFiles(folder) {
    const out = [];
    for (const entry of fs.readdirSync(folder, { withFileTypes: true })) {
        const full = path.join(folder, entry.name);
        if (entry.isDirectory()) {
            if (!['tools', 'docs', '.github', '.git', 'Locales', 'node_modules'].includes(entry.name)) out.push(...luaFiles(full));
        } else if (entry.name.endsWith('.lua')) {
            out.push(full);
        }
    }
    return out;
}

const usedKeys = new Set();
const usedRules = new Set();
const dynamicPrefixes = [];
for (const file of luaFiles(dir)) {
    const code = fs.readFileSync(file, 'utf8');
    for (const match of code.matchAll(/\bL\.([A-Z][A-Z0-9_]*)/g)) usedKeys.add(match[1]);
    for (const match of code.matchAll(/\b(?:ns\.Text|Notice)\("([A-Z][A-Z0-9_]*)"/g)) usedKeys.add(match[1]);
    for (const match of code.matchAll(/\bOpenOffer\("[a-z]+", [^,]+, "([A-Z][A-Z0-9_]*)"/g)) usedKeys.add(match[1]);
    // L["PREFIX_" .. something]: every key with that prefix counts as used
    for (const match of code.matchAll(/\bL\["([A-Z][A-Z0-9_]*_)" \.\./g)) dynamicPrefixes.push(match[1]);
    for (const match of code.matchAll(/(?:Add\(list, |rule = |Variant\()"([A-Z][A-Z0-9_]*)"/g)) usedRules.add(match[1]);
}
for (const key of en.keys) if (dynamicPrefixes.some((p) => key.startsWith(p))) usedKeys.add(key);
usedKeys.delete('V');
usedKeys.delete('RULE_SHORT');
usedKeys.delete('PULL_QUIPS');
usedKeys.delete('DEF_TIPS');
for (const key of usedKeys) if (!en.keys.has(key)) { console.log(`used but not defined: ${key}`); failed++; }
for (const rule of usedRules) if (!en.rules.has(rule)) { console.log(`verdict used but not defined: ${rule}`); failed++; }
// Every finding rule (Add(list, ...)) needs a short form for the details sheet
for (const match of fs.readFileSync(path.join(dir, 'Analysis', 'Rules.lua'), 'utf8').matchAll(/(?:Add\(list, |rule = )"([A-Z][A-Z0-9_]*)"/g)) {
    if (!en.shorts.has(match[1])) { console.log(`finding without short form: ${match[1]}`); failed++; }
}
for (const key of en.keys) if (!usedKeys.has(key) && !['V', 'RULE_SHORT', 'PULL_QUIPS', 'DEF_TIPS'].includes(key)) console.log(`defined but unused: ${key}`);
for (const rule of en.rules) if (!usedRules.has(rule)) console.log(`verdict defined but unused: ${rule}`);
console.log(`${usedKeys.size} keys and ${usedRules.size} verdicts used, ${en.keys.size} keys and ${en.rules.size} verdicts defined, ${failed} problems`);
process.exit(failed ? 1 : 0);
