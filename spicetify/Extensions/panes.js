// Keyboard control for Spotify, matching Cursor and nvim. Press ? in Spotify for the list.
// After editing this file, run ~/.config/spicetify/apply.sh.
(function panes() {
  const $ = (s, el = document) => el.querySelector(s);
  const S = window.Spicetify;
  if (!$(".Root__main-view") || !$(".Root__nav-bar") || !S?.Platform?.PlayerAPI) return setTimeout(panes, 200);

  // keys:start — written by `keys apply` from ~/.config/keys/keys.conf
  const PANE_KEYS = {"sidebarLeft": {"code": "KeyH", "meta": true, "alt": true, "ctrl": false, "shift": false, "label": "Cmd+Opt+H"}, "sidebarRight": {"code": "KeyL", "meta": true, "alt": true, "ctrl": false, "shift": false, "label": "Cmd+Opt+L"}, "focusLeft": {"code": "KeyH", "meta": false, "alt": false, "ctrl": true, "shift": false, "label": "Ctrl+H"}, "focusRight": {"code": "KeyL", "meta": false, "alt": false, "ctrl": true, "shift": false, "label": "Ctrl+L"}};
  // keys:end
  const matchKey = (e, k) => e.code === k.code && e.metaKey === k.meta && e.altKey === k.alt && e.ctrlKey === k.ctrl && e.shiftKey === k.shift;

  const HELP = [
    ["Panes", [
      [`${PANE_KEYS.sidebarLeft.label} / ${PANE_KEYS.sidebarRight.label}`, "Hide or show the left / right side"],
      [`${PANE_KEYS.focusLeft.label} / ${PANE_KEYS.focusRight.label}`, "Focus one pane left / right"],
      ["j  k", "Down / up"],
      ["gg  G", "Top / bottom"],
      ["Enter", "Play or open the selected item"],
      ["f", "Click anything by typing its letters"],
    ]],
    ["Playing", [
      ["Space", "Play or pause"],
      ["n  p", "Next / previous song"],
      ["<  >", "Back / forward 10 seconds"],
      ["m", "Like or unlike this song"],
      ["a", "Add this song to a playlist"],
      ["e", "Queue the selected song"],
    ]],
    ["Go to", [
      ["/", "Search (Esc to leave)"],
      ["H  L", "Page back / forward"],
      ["z", "Queue"],
      ["gc", "The playing song, in its playlist"],
      ["gh", "Home"],
      ["gl", "Library"],
      ["gy", "Liked Songs"],
    ]],
  ];

  const root = document.documentElement;
  const PANES = [
    { name: "left", el: () => $(".Root__nav-bar") },
    { name: "main", el: () => $(".Root__main-view") },
    { name: "right", el: () => $(".Root__right-sidebar") },
  ];
  const [LEFT, MAIN, RIGHT] = [0, 1, 2];
  const { History, LibraryAPI, PlayerAPI, PlaylistAPI, RootlistAPI } = S.Platform;
  // Player.data can stay empty until the song changes, so ask the player itself.
  const playing = () => PlayerAPI.getState() ?? {};
  const QUEUE_BUTTON = "[data-testid=control-button-queue]";
  const SEARCH = "input[data-top-bar-search]";

  const style = document.createElement("style");
  style.textContent = `
    .hide-left .Root__nav-bar, .hide-right .Root__right-sidebar { display: none !important; }
    .hide-left .Root__main-view, .hide-right .Root__main-view { width: auto !important; }
    .hide-left .Root__main-view { margin-inline-start: calc(-1 * var(--panel-gap)) !important; }
    .hide-right .Root__main-view { margin-inline-end: calc(-1 * var(--panel-gap)) !important; }
    [data-pane-focus].Root__main-view, [data-pane-focus].Root__right-sidebar,
    [data-pane-focus] .main-yourLibraryX-entryPoints { border-color: var(--pane, var(--spice-border-active)) !important; }
    [data-pane-target]:focus { outline: none !important; }
    [data-key-row] { scroll-margin-block: 24px; }
    .Root__main-view [data-key-row] { scroll-margin-top: 130px; }
    [data-key-row]:focus { outline: 1px solid var(--pane, var(--spice-border-active)) !important; outline-offset: -1px; }

    .keys-hint { position: fixed; z-index: 10001; padding: 0 5px; font: 700 13px/18px var(--font-family, monospace);
      color: var(--spice-main); background: var(--spice-border-active); text-transform: uppercase; pointer-events: none; }
    .keys-overlay { position: fixed; inset: 0; z-index: 10000; display: flex; justify-content: center; align-items: flex-start;
      padding-top: 14vh; background: rgba(0, 0, 0, .45); }
    .keys-box { max-height: 70vh; overflow: auto; padding: 16px 20px; color: var(--spice-text); background: var(--spice-main);
      border: 1px solid var(--spice-border-active); font: 14px/1.7 var(--font-family, monospace); }
    .keys-help { display: flex; flex-wrap: wrap; gap: 12px 40px; }
    .keys-box h2 { margin: 0 0 6px; font: inherit; color: var(--spice-border-active); }
    .keys-box dl { display: grid; grid-template-columns: auto auto; gap: 0 18px; margin: 0; }
    .keys-box dd { margin: 0; color: var(--spice-subtext); }
    .keys-picker { width: min(560px, 90vw); }
    .keys-picker input { width: 100%; padding: 6px 0; color: inherit; background: none; border: 0; outline: 0;
      border-bottom: 1px solid var(--spice-border-inactive); font: inherit; }
    .keys-picker ul { margin: 8px 0 0; padding: 0; list-style: none; }
    .keys-picker li { padding: 2px 8px; overflow: hidden; white-space: nowrap; text-overflow: ellipsis; cursor: pointer; }
    .keys-picker li[aria-selected=true] { background: var(--spice-highlight); }
    .keys-picker small { margin-left: 12px; font-size: inherit; color: var(--spice-subtext); }`;
  document.head.append(style);

  const say = (text, isError = false) => S.showNotification(text, isError);
  const visible = (el) => !!el && el.getClientRects().length > 0;

  // ---- hide and show ----
  const isHidden = (side) => root.classList.contains(`hide-${side}`);
  const setHidden = (side, hidden) => {
    root.classList.toggle(`hide-${side}`, hidden);
    localStorage.setItem(`panes:hide-${side}`, hidden ? "1" : "");
    if (hidden && PANES[current].name === side) focusPane(MAIN);
  };
  // Spotify can also close the right sidebar itself, down to a thin strip.
  const rightClosed = () => !$(".Root__right-sidebar-expanded");
  const openRight = () =>
    document.body.dispatchEvent(new KeyboardEvent("keydown", {
      key: "R", code: "KeyR", keyCode: 82, which: 82, altKey: true, shiftKey: true, bubbles: true, cancelable: true,
    }));
  const toggle = (side) => {
    if (side === "right" && rightClosed()) {
      setHidden(side, false);
      openRight();
    } else setHidden(side, !isHidden(side));
  };

  // ---- focus ----
  let current = MAIN;
  const lastFocus = {};
  const usable = (i) => i === MAIN || (!isHidden(PANES[i].name) && !(i === RIGHT && rightClosed()));
  const paneOf = (node) => PANES.findIndex((p) => p.el()?.contains(node));
  const highlighted = () => $("[data-pane-focus]");
  const highlight = (el) => {
    highlighted()?.removeAttribute("data-pane-focus");
    el?.setAttribute("data-pane-focus", "");
  };

  function focusPane(i) {
    const { name, el: find } = PANES[i];
    const view = viewOf(i);
    current = i;
    highlight(find());
    const last = lastFocus[name];
    if (view.contains(last) && visible(last)) return last.focus({ preventScroll: true });
    const row = rowsOf(view).find(inView);
    if (row) return select(row);
    const target = scrollerOf(view) ?? view;
    if (!target.hasAttribute("tabindex")) target.tabIndex = -1;
    target.setAttribute("data-pane-target", "");
    target.focus({ preventScroll: true });
  }
  const move = (step) => {
    let i = current + step;
    while (PANES[i] && !usable(i)) i += step;
    if (PANES[i]) focusPane(i);
    else focusPane(usable(current) ? current : MAIN);
  };

  document.addEventListener("focusin", (e) => {
    const i = paneOf(e.target);
    if (i < 0) return;
    current = i;
    if (highlighted()) highlight(PANES[i].el());
    // Only remember real items, so a new page starts at its track list.
    if (!e.target.matches("main, aside, [data-pane-target]")) lastFocus[PANES[i].name] = e.target;
  });
  // With the mouse, drop the highlight but remember which pane was used.
  document.addEventListener("pointerdown", (e) => {
    highlight(null);
    const i = paneOf(e.target);
    if (i >= 0) current = i;
  }, true);

  // Player bar buttons that open the right sidebar should bring it back.
  const OPENERS = `${QUEUE_BUTTON}, [data-testid=cover-art-button], [aria-describedby=connect-message-nudge]`;
  document.addEventListener("click", (e) => {
    const button = e.target.closest?.(OPENERS);
    if (!button || !isHidden("right")) return;
    setHidden("right", false);
    // It was already on this view, so the click would close it again.
    if (button.dataset.active === "true" && !rightClosed()) e.stopImmediatePropagation();
  }, true);

  // ---- rows: songs, playlists, search results, the queue ----
  const centerOf = (el) => {
    const r = el.getBoundingClientRect();
    return document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
  };
  // The right sidebar stacks its views, so use the one on top.
  const viewOf = (i) => {
    const el = PANES[i].el();
    return (i === RIGHT && centerOf(el)?.closest("aside")) || el;
  };
  // Full-width rows only: this skips the cards in carousels, column titles and empty spacers.
  const rowsOf = (view) =>
    [...view.querySelectorAll("[role=row]")].filter((r) =>
      r.clientHeight > 20 && r.clientWidth > view.clientWidth * 0.6 && $("button, [role=button]", r) && !$("[role=columnheader]", r));
  const scrollerOf = (view) => {
    for (let el = centerOf(view); el && el !== view.parentElement; el = el.parentElement)
      if (el.scrollHeight > el.clientHeight + 4 && /auto|scroll/.test(getComputedStyle(el).overflowY)) return el;
  };
  const inView = (row) => {
    const r = row.getBoundingClientRect();
    const pane = PANES[paneOf(row)].el().getBoundingClientRect();
    return r.top >= pane.top - 2 && r.bottom <= pane.bottom + 2;
  };
  const select = (row) => {
    row.tabIndex = -1;
    row.setAttribute("data-key-row", "");
    row.focus({ preventScroll: true });
    row.scrollIntoView({ block: "nearest" });
  };
  const selected = () => document.activeElement?.closest?.("[data-key-row]");

  function step(n) {
    if (!usable(current)) current = MAIN;
    const view = viewOf(current);
    highlight(PANES[current].el());
    const rows = rowsOf(view);
    const at = rows.indexOf(document.activeElement?.closest?.("[role=row]"));
    const next = at >= 0 && inView(rows[at]) ? rows[at + n] : rows.filter(inView).at(n > 0 ? 0 : -1);
    if (next) select(next);
    else scrollerOf(view)?.scrollBy({ top: n * 120 });
  }
  function jump(toEnd) {
    if (!usable(current)) current = MAIN;
    const view = viewOf(current);
    highlight(PANES[current].el());
    const scroller = scrollerOf(view);
    if (scroller) scroller.scrollTop = toEnd ? scroller.scrollHeight : 0;
    // Long lists only draw the rows on screen, so wait for the new ones.
    const turn = ++turns;
    setTimeout(() => {
      const row = rowsOf(view).filter(inView).at(toEnd ? -1 : 0);
      if (row && turn === turns) select(row);
    }, 200);
  }

  // Spotify keeps each row's song or playlist in the React data behind it.
  function uriOf(row) {
    let node = row[Object.keys(row).find((k) => k.startsWith("__reactFiber"))];
    for (let i = 0; node && i < 14; i++, node = node.return) {
      const p = node.memoizedProps;
      const uri = [p?.uri, p?.item?.uri, p?.track?.uri].find((u) => typeof u === "string" && u.startsWith("spotify:"));
      if (uri) return uri;
    }
  }

  let turns = 0; // goes up on every key, so a slow page can't steal focus later
  function selectWhenReady(pane, find) {
    const turn = ++turns;
    let tries = 0;
    setTimeout(function look() {
      if (turn !== turns || tries++ > 40) return;
      const row = find();
      if (!row) return setTimeout(look, 100);
      current = pane;
      highlight(PANES[pane].el());
      select(row);
    }, 50);
  }

  function open(row) {
    if (paneOf(row) !== LEFT) {
      const buttons = [...row.querySelectorAll("button")];
      const play = buttons.find((b) => b.matches(".main-trackList-rowImagePlayButton") || /^(Play|Pause)\b/.test(b.getAttribute("aria-label")));
      return play?.click();
    }
    // Folders open and close in place, like a file tree.
    const arrow = $("[aria-expanded]", row);
    if (arrow) {
      const uri = uriOf(row);
      arrow.click();
      return selectWhenReady(LEFT, () => rowsOf(PANES[LEFT].el()).find((r) => uriOf(r) === uri));
    }
    const mainRow = () => rowsOf(PANES[MAIN].el()).find(inView);
    const old = mainRow();
    const [oldUri, path] = [old && uriOf(old), History.location.pathname];
    $("[role=button], button", row).click();
    selectWhenReady(MAIN, () => {
      const now = mainRow();
      return now && (now !== old || uriOf(now) !== oldUri || History.location.pathname === path) && now;
    });
  }

  // ---- songs ----
  const isSong = (uri) => /^spotify:(track|episode|local):/.test(uri ?? "");

  async function like() {
    const { uri } = playing().item ?? {};
    if (!uri) return say("Nothing is playing", true);
    if (!/^spotify:(track|episode):/.test(uri)) return say("Spotify can't like this one", true);
    // Spotify shows its own message for this.
    const [liked] = [await LibraryAPI.contains(uri)].flat();
    await (liked ? LibraryAPI.remove({ uris: [uri] }) : LibraryAPI.add({ uris: [uri] }));
  }

  async function queueSelected() {
    const uri = selected() && uriOf(selected());
    if (!isSong(uri)) return say("Select a song first, with j and k", true);
    await S.addToQueue([{ uri }]);
    say("Added to queue");
  }

  function goToPlaying() {
    const { context, item } = playing();
    if (!item) return say("Nothing is playing", true);
    const uri = context?.uri ?? "";
    const [, type, id] = uri.match(/^spotify:(playlist|album|artist|show):(\w+)$/) ?? [];
    let to;
    if (type === "playlist") to = { pathname: `/playlist/${id}`, search: `?${new URLSearchParams({ uid: item.uid ?? "", uri: item.uri })}` };
    else if (type === "album") to = { pathname: `/album/${id}`, search: `?highlight=${item.uri}` };
    else if (type) to = { pathname: `/${type}/${id}` };
    else if (/:collection(:|$)/.test(uri)) to = { pathname: "/collection/tracks", search: `?${new URLSearchParams({ uid: item.uid ?? "", uri: item.uri })}` };
    else if (item.album?.uri) to = { pathname: `/album/${item.album.uri.split(":").pop()}`, search: `?highlight=${item.uri}` };
    else return say("Can't tell where this is playing from", true);
    History.push(to);
    selectWhenReady(MAIN, () => rowsOf(PANES[MAIN].el()).find((r) => uriOf(r) === item.uri && inView(r)));
  }

  // ---- overlays: only one at a time, and it gets every key ----
  let overlay = null;
  const closeOverlay = () => {
    const back = overlay?.back;
    overlay?.el.remove();
    overlay = null;
    if (back?.isConnected) back.focus({ preventScroll: true });
  };
  const openOverlay = (el, onKey) => {
    closeOverlay();
    overlay = { el, onKey, back: document.activeElement };
    document.body.append(el);
  };
  const box = (className) => {
    const el = document.createElement("div");
    el.className = "keys-overlay";
    el.innerHTML = `<div class="keys-box ${className}"></div>`;
    el.addEventListener("click", (e) => e.target === el && closeOverlay());
    return el;
  };

  function showHelp() {
    const el = box("keys-help");
    for (const [title, keys] of HELP) {
      const part = document.createElement("div");
      part.innerHTML = "<h2></h2><dl></dl>";
      $("h2", part).textContent = title;
      for (const pair of keys) pair.forEach((text, i) => {
        const cell = document.createElement(i ? "dd" : "dt");
        cell.textContent = text;
        $("dl", part).append(cell);
      });
      el.firstChild.append(part);
    }
    openOverlay(el, (e) => {
      e.preventDefault();
      if (!["Shift", "Control", "Alt", "Meta"].includes(e.key)) closeOverlay();
    });
  }

  const recentKey = "panes:recent-playlists";
  const recent = () => JSON.parse(localStorage.getItem(recentKey) || "[]");

  async function addTo(playlist, song) {
    try {
      const { items } = await PlaylistAPI.getContents(playlist.uri);
      if (items.some((i) => i.uri === song.uri)) return say(`Already in ${playlist.name}: ${song.name}`);
      // Spotify shows its own message once this is done.
      await PlaylistAPI.add(playlist.uri, [song.uri], { after: "end" });
      localStorage.setItem(recentKey, JSON.stringify([playlist.uri, ...recent().filter((u) => u !== playlist.uri)].slice(0, 20)));
    } catch (error) {
      console.error("[panes] add to playlist", error);
      say(`Couldn't add to ${playlist.name}`, true);
    }
  }

  async function pickPlaylist() {
    const song = playing().item;
    if (!isSong(song?.uri)) return say("Nothing to add", true);
    const el = box("keys-picker");
    el.firstChild.innerHTML = `<h2></h2><input placeholder="Playlist name" spellcheck="false"><ul role="listbox"></ul>`;
    $("h2", el).textContent = `Add "${song.name}" to`;
    const [input, list] = [$("input", el), $("ul", el)];
    let all = [], shown = [], at = 0;

    const draw = () => {
      const words = input.value.toLowerCase().split(/\s+/).filter(Boolean);
      const starts = (p) => (words.length && p.name.toLowerCase().startsWith(words[0]) ? 0 : 1);
      shown = all.filter((p) => words.every((w) => `${p.folder} ${p.name}`.toLowerCase().includes(w)))
        .sort((a, b) => starts(a) - starts(b)).slice(0, 12);
      at = Math.max(0, Math.min(at, shown.length - 1));
      list.replaceChildren(...shown.map((p, i) => {
        const li = document.createElement("li");
        li.setAttribute("role", "option");
        li.setAttribute("aria-selected", i === at);
        li.textContent = p.name;
        if (p.folder) li.append(Object.assign(document.createElement("small"), { textContent: p.folder }));
        li.onclick = () => choose(p);
        return li;
      }));
    };
    const choose = (p) => { closeOverlay(); if (p) addTo(p, song); };
    input.oninput = () => { at = 0; draw(); };

    openOverlay(el, (e) => {
      const down = e.key === "ArrowDown" || (e.ctrlKey && "jn".includes(e.key));
      const up = e.key === "ArrowUp" || (e.ctrlKey && "kp".includes(e.key));
      if (e.key === "Escape") closeOverlay();
      else if (e.key === "Enter") choose(shown[at]);
      else if (down || up) { at += down ? 1 : -1; draw(); }
      else return; // typing
      e.preventDefault();
    });
    input.focus();

    const flatten = (items, folder = "") => items.flatMap((i) =>
      i.type === "folder" ? flatten(i.items, folder ? `${folder} / ${i.name}` : i.name) : i.type === "playlist" && i.canAdd ? [{ uri: i.uri, name: i.name, folder }] : []);
    all = flatten((await RootlistAPI.getContents()).items);
    const order = recent();
    const rank = (p) => (order.includes(p.uri) ? order.indexOf(p.uri) : order.length);
    all = all.map((p, i) => [p, i]).sort(([a, i], [b, j]) => rank(a) - rank(b) || i - j).map(([p]) => p);
    draw();
  }

  function showHints() {
    const seen = [];
    const items = [...document.querySelectorAll("a[href], button, [role=button], [role=option], [role=tab], [role=checkbox], input:not([type=range])")]
      .map((el) => ({ el, r: el.getBoundingClientRect() }))
      .filter(({ el, r }) => {
        if (r.width < 8 || r.height < 8 || r.top < 0 || r.left < 0 || r.bottom > innerHeight + 8 || r.right > innerWidth + 8) return false;
        const top = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
        if (!top || !(el === top || el.contains(top))) return false;
        // A card's picture and its title are often the same link, and some buttons sit inside another.
        const same = seen.some((s) => s.el.contains(el) || (el.href && s.el.href === el.href && Math.abs(s.r.left - r.left) < 250 && Math.abs(s.r.top - r.top) < 300));
        if (!same) seen.push({ el, r });
        return !same;
      });
    if (!items.length) return;
    const letters = "asdfghjklqwertyuiopzxcvbnm";
    const label = (i) => (items.length <= 26 ? letters[i] : letters[Math.floor(i / 26) % 26] + letters[i % 26]);
    const el = Object.assign(document.createElement("div"), { className: "keys-hints" }); // the theme hides divs without a class
    const taken = [];
    const hints = items.slice(0, 26 * 26).map(({ el: target, r }, i) => {
      // Some rows have two buttons in the same corner: open and play.
      while (taken.some((t) => Math.abs(t.left - r.left) < 26 && Math.abs(t.top - r.top) < 18)) r = { left: r.left + 28, top: r.top };
      taken.push(r);
      const tag = Object.assign(document.createElement("span"), { className: "keys-hint", textContent: label(i) });
      tag.style.left = `${r.left}px`;
      tag.style.top = `${r.top}px`;
      el.append(tag);
      return { target, tag, label: label(i) };
    });
    let typed = "";
    openOverlay(el, (e) => {
      if (["Shift", "Control", "Alt", "Meta"].includes(e.key)) return;
      e.preventDefault();
      typed += e.key.toLowerCase();
      const left = hints.filter((h) => h.label.startsWith(typed));
      if (e.key.length > 1 || !left.length) return closeOverlay();
      if (left[0].label === typed) {
        closeOverlay();
        const { target } = left[0];
        return target.matches("input") ? target.focus() : target.click();
      }
      for (const h of hints) h.tag.style.display = h.label.startsWith(typed) ? "" : "none";
    });
  }
  // Hints would point at the wrong things once the page moves.
  for (const type of ["wheel", "pointerdown", "resize"]) window.addEventListener(type, () => overlay && !overlay.el.matches(".keys-overlay") && closeOverlay(), true);

  // ---- keys ----
  const KEYS = {
    j: () => step(1),
    k: () => step(-1),
    ArrowDown: () => step(1),
    ArrowUp: () => step(-1),
    G: () => jump(true),
    n: () => PlayerAPI.skipToNext(),
    p: () => PlayerAPI.skipToPrevious(),
    "<": () => PlayerAPI.seekBackward(10000),
    ">": () => PlayerAPI.seekForward(10000),
    m: like,
    a: pickPlaylist,
    e: queueSelected,
    "/": () => { $(SEARCH)?.focus(); $(SEARCH)?.select(); },
    H: () => History.goBack(),
    L: () => History.goForward(),
    z: () => $(QUEUE_BUTTON)?.click(),
    f: showHints,
    "?": showHelp,
    gg: () => jump(false),
    gc: goToPlaying,
    gh: () => History.push("/"),
    gl: () => { setHidden("left", false); focusPane(LEFT); },
    gy: () => History.push("/collection/tracks"),
  };
  const REPEATS = ["j", "k", "ArrowDown", "ArrowUp", "<", ">"];
  const TYPING = "input:not([type=range]):not([type=checkbox]), textarea, [contenteditable=true], [role=textbox]";
  const spotifyPopup = () => [...document.querySelectorAll("[role=dialog], [role=menu], dialog[open]")].some((el) => el.checkVisibility({ visibilityProperty: true, opacityProperty: true }));

  let pendingG = 0;
  function letterKey(e) {
    if (e.key === "Shift") return false;
    const afterG = Date.now() - pendingG < 1000;
    pendingG = 0;
    // Arrows keep working as usual in sliders, filters and other controls.
    if (e.key.startsWith("Arrow") && (paneOf(e.target) < 0 || e.target.closest("[role=listbox], [role=slider], [role=tablist], input"))) return false;
    if (e.key === "Enter") {
      if (!document.activeElement?.matches("[data-key-row]")) return false;
      turns++;
      if (!e.repeat) open(document.activeElement);
      return true;
    }
    if (e.key === "g" && !afterG) {
      if (!e.repeat) pendingG = Date.now();
      return true;
    }
    const action = KEYS[afterG ? `g${e.key}` : e.key];
    if (!action || !Object.hasOwn(KEYS, afterG ? `g${e.key}` : e.key)) return afterG;
    turns++;
    if (!e.repeat || REPEATS.includes(e.key)) Promise.resolve(action()).catch((error) => {
      console.error("[panes]", error);
      say("That didn't work", true);
    });
    return true;
  }

  window.addEventListener("keydown", (e) => {
    if (overlay) {
      overlay.onKey(e);
      return e.stopImmediatePropagation();
    }
    if (matchKey(e, PANE_KEYS.sidebarLeft)) {
      if (!e.repeat) toggle("left");
    } else if (matchKey(e, PANE_KEYS.sidebarRight)) {
      if (!e.repeat) toggle("right");
    } else if (matchKey(e, PANE_KEYS.focusLeft)) move(-1);
    else if (matchKey(e, PANE_KEYS.focusRight)) move(1);
    else if (e.metaKey || e.ctrlKey || e.altKey || e.isComposing) return;
    else if (e.target.closest?.(TYPING)) {
      // Let Spotify close its suggestions first, then go back to the page.
      if (e.key === "Escape" && e.target.matches(SEARCH)) setTimeout(() => { e.target.blur(); focusPane(MAIN); });
      return;
    } else if (spotifyPopup() || !letterKey(e)) return;
    e.preventDefault();
    e.stopImmediatePropagation();
  }, true);

  for (const side of ["left", "right"]) root.classList.toggle(`hide-${side}`, !!localStorage.getItem(`panes:hide-${side}`));
})();
