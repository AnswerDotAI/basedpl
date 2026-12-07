import {symbols, spellings, keyboard} from './language.js';

export default () => {
    const comments = new Set(symbols.filter(s => s.kind === 'comment').flatMap(s => [...s.glyph, ...s.hanzi.join('')]));
    // US physical keys, before macOS Option or another layout transforms event.key.
    const punctuation = {Backquote: '`~', Minus: '-_', Equal: '=+', BracketLeft: '[{', BracketRight: ']}',
        Backslash: '\\|', Semicolon: ';:', Quote: "'\"", Comma: ',<', Period: '.>', Slash: '/?'};
    function usKey({code, shiftKey}) {
        if (/^Key[A-Z]$/.test(code)) return shiftKey ? code.slice(3) : code.slice(3).toLowerCase();
        if (/^Digit[0-9]$/.test(code)) return shiftKey ? ')!@#$%^&*('[Number(code[5])] : code[5];
        if (code === 'Space') return ' ';
        return punctuation[code]?.[Number(shiftKey)];
    }

    // The next stroke completes this dead-key state.
    let pending = null;
    const act = action => typeof action === 'string' ? (pending = null, action) : (pending = action.state, '');
    // What a key types: `{text, stop}`, where `stop` means the key itself does nothing more, or nothing for an ordinary key.
    // `option` is whether an Option chord counts here.
    function press(ev, option) {
        const state = keyboard.states[pending], key = usKey(ev), plain = !ev.ctrlKey && !ev.metaKey;
        pending = null;
        const stroke = ev.key === 'Backspace' ? '\b' : ev.key === 'Escape' ? '\x1b' : plain ? key : undefined;
        const follow = state?.keys[stroke];
        if (follow !== undefined) return {text: act(follow), stop: true};
        // Native Option can hide the alias character; accept its US physical chord too.
        const action = option && ev.altKey && plain
            ? keyboard.alt_aliases[ev.key] ?? (Object.values(keyboard.alt_aliases).includes(key) ? key : keyboard.option[key]) : null;
        if (action || state) return {text: (state?.terminator ?? '') + (action ? act(action) : ''), stop: !!action};
    }
    const reset = () => { pending = null; };

    function matches(query) {
        query = query.toLowerCase();
        return spellings.find(([word]) => word.startsWith(query))?.[1] ?? [];
    }

    function inCode(text, python = false) {
        let quote = '', comment = false;
        for (let i = 0; i < text.length; i++) {
            const c = text[i];
            if (comment) { if (c === '\n') comment = false; }
            else if (quote) {
                if (python && c === '\\') i++;
                else if (text.startsWith(quote, i)) { i += quote.length - 1; quote = ''; }
            } else if (c === "'" && !python) {
                if (text.startsWith("''", i) && !text.startsWith("'''", i)) i++;
                else {
                    if (i + 2 >= text.length) return false;
                    i += 2;
                }
            } else if (c === "'" || c === '"') {
                quote = python && text.startsWith(c.repeat(3), i) ? c.repeat(3) : c;
                i += quote.length - 1;
            } else if (python ? c === '#' : comments.has(c)) comment = true;
        }
        return !quote && !comment;
    }

    function bplStart(e) {
        if (e.bpl) return 0;
        const header = /^%%(?:bpl|apl)[^\S\n]*(?:\r?\n|$)/.exec(e.text);
        if (header) return e.pos >= header[0].length ? header[0].length : -1;
        const start = e.text.lastIndexOf('\n', e.pos - 1) + 1;
        const line = /^[ \t]*(?:[\p{ID_Start}_][\p{ID_Continue}]*[ \t]*=[ \t]*)?%bpl[ \t]+/u.exec(e.text.slice(start, e.pos));
        return line && inCode(e.text.slice(0, start), true) ? start + line[0].length : -1;
    }

    function entry(e) {
        const body = bplStart(e), start = e.text.lastIndexOf('`', e.pos - 1);
        if (body < 0 || start < body || !e.empty || !inCode(e.text.slice(body, start))) return;
        const query = e.text.slice(start + 1, e.pos);
        if (/^[a-z]*$/i.test(query)) return {start, query, found: matches(query)};
    }

    return {matches, inCode, bplStart, entry, press, reset};
};
