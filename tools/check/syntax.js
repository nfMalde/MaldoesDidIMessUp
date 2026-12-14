// Syntax check of every Lua file the toc loads, with luaparse (Lua 5.1, like the game).
const fs = require('fs');
const path = require('path');
const luaparse = require('luaparse');

const dir = process.argv[2];
const ADDON = 'MaldoesDidIMessUp';

const toc = fs.readFileSync(path.join(dir, ADDON + '.toc'), 'utf8');
const files = toc
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter((l) => l.endsWith('.lua'))
    .map((l) => l.replace(/\\/g, '/'));

// Globals the addon may write. Writing any other global (even `X = X or {}`
// with Blizzard's own table) taints that variable for the Blizzard UI: the game
// then blocks protected actions such as the game menu ("has been blocked from an
// action only available to the Blizzard UI"). Fields of Blizzard tables
// (StaticPopupDialogs.X, SlashCmdList.X) are not variables and stay allowed.
const OWN_GLOBALS = [/^MaldoesDidIMessUp/, /^SLASH_MALDOESDIMU\d+$/];

function globalWrites(ast) {
    const found = [];
    const visit = (node) => {
        if (!node || typeof node !== 'object') return;
        if (Array.isArray(node)) { node.forEach(visit); return; }
        if (node.type === 'AssignmentStatement') {
            for (const v of node.variables) {
                if (v.type === 'Identifier' && !v.isLocal) found.push({ name: v.name, line: v.loc.start.line });
            }
        }
        if (node.type === 'FunctionDeclaration' && !node.isLocal && node.identifier
            && node.identifier.type === 'Identifier') {
            found.push({ name: node.identifier.name, line: node.identifier.loc.start.line });
        }
        for (const key of Object.keys(node)) {
            if (key !== 'loc' && key !== 'range') visit(node[key]);
        }
    };
    visit(ast);
    return found.filter((w) => !OWN_GLOBALS.some((re) => re.test(w.name)));
}

let failed = 0;
for (const file of files) {
    const full = path.join(dir, file);
    if (!fs.existsSync(full)) {
        failed++;
        console.log(`FAIL ${file}: listed in the toc but missing`);
        continue;
    }
    const code = fs.readFileSync(full, 'utf8');
    try {
        const ast = luaparse.parse(code, { luaVersion: '5.1', comments: false, scope: true, locations: true });
        const writes = globalWrites(ast);
        if (writes.length) {
            failed++;
            for (const w of writes) console.log(`FAIL ${file}:${w.line}: writes the global ${w.name} (taints the Blizzard UI)`);
        } else {
            console.log(`ok   ${file}`);
        }
    } catch (error) {
        failed++;
        console.log(`FAIL ${file}: ${error.message}`);
    }
}
for (const extra of ['stubs.lua', 'test.lua']) {
    const code = fs.readFileSync(path.join(__dirname, extra), 'utf8');
    try {
        luaparse.parse(code, { luaVersion: '5.1', comments: false });
        console.log(`ok   tools/check/${extra}`);
    } catch (error) {
        failed++;
        console.log(`FAIL tools/check/${extra}: ${error.message}`);
    }
}
process.exit(failed ? 1 : 0);
