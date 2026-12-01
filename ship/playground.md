---
title: Playground
description: Run BPL in your browser.
toc: false
---

Press **▶ Run**, or Ctrl-Enter (Cmd-Enter on a Mac), to run the code. To enter a glyph, type a backtick and the glyph's name, such as `` `iota ``, or click the glyph in the language bar.

The interpreter runs in your browser. It is the latest release of the npm package [`basedpl`](https://www.npmjs.com/package/basedpl). Names you create persist between runs. **⏹ Stop** ends the session and starts a new one.

::: {.column-screen-inset-right}
```{=html}
<div id="bpl-toolbar"></div>
<div id="playground">
<div id="history"></div>
<div class="playground-editor">
<div id="code" class="bpl-editor" data-bpl></div>
<div class="bpl-buttons">
<button id="run" class="bpl-btn bpl-btn-primary" type="button" title="Run" aria-label="Run" disabled>▶</button>
<button id="stop" class="bpl-btn" type="button" title="Stop" aria-label="Stop" disabled>⏹</button>
</div>
</div>
</div>
<script type="module" src="playground/page.js"></script>
```
:::
