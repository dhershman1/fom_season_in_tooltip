#macro SEASON_IN_TOOLTIP_CONFIG_VERSION 1

#macro SEASON_IN_TOOLTIP_PAD 7
#macro SEASON_IN_TOOLTIP_LINE_H 13
#macro SEASON_IN_TOOLTIP_BOTTOM_MARGIN 4
#macro SEASON_IN_TOOLTIP_STAT_ROOT_RESERVE 14
#macro SEASON_IN_TOOLTIP_ICON_STEP 12

function __season_in_tooltip_runtime() {
  if (global[$ "season_in_tooltip"] == undefined) {
    global.season_in_tooltip = {
      registered_hooks: undefined,
      config: undefined,
      pending_tooltip: undefined,
      season_cache: undefined,
      description_cache: undefined,
    };
  }

  return global.season_in_tooltip;
}

function season_in_tooltip_callbacks() {
  var _rt = __season_in_tooltip_runtime();

  if (_rt.registered_hooks != undefined) return;
  _rt.registered_hooks = true;

  try {
    mmapi_filter("item.display_description", season_in_tooltip_on_description);
  } catch (_e) {
    mmapi_warn_rate_limited("season_in_tooltip.callbacks", "season_in_tooltip", "failed to register item.display_description: " + string(_e));
  }

  try {
    mmapi_on("ui.menu_opened", season_in_tooltip_menu_opened);
  } catch (_e) {
    mmapi_warn_rate_limited("season_in_tooltip.callbacks", "season_in_tooltip", "failed to register ui.menu_opened: " + string(_e));
  }
}

function season_in_tooltip_on_description(_desc, _extra) {
  try {
    if (_extra != undefined && _extra[$ "item"] != undefined) {
      var _key = format("{ItemId}", _extra.item.item_id);
      var _rt = __season_in_tooltip_runtime();
      if (_rt.description_cache == undefined) _rt.description_cache = {};
      _rt.description_cache[$ _key] = _desc;
    }
  } catch (_e) {
    mmapi_warn_rate_limited("season_in_tooltip.on_description", "season_in_tooltip", "on_description failed: " + string(_e));
  }

  return _desc;
}

function season_in_tooltip_config() {
  var _rt = __season_in_tooltip_runtime();

  if (_rt.config != undefined) return _rt.config;

  var _cfg = {
    show_on_crops: true,
    show_on_bugs: true,
    show_on_fish: true,
  };

  try {
    var _src = mmapi_config_read_valid("season_in_tooltip", SEASON_IN_TOOLTIP_CONFIG_VERSION);

    _cfg.show_on_crops = mmapi_config_bool(_src, "show_on_crops", true);
    _cfg.show_on_bugs = mmapi_config_bool(_src, "show_on_bugs", true);
    _cfg.show_on_fish = mmapi_config_bool(_src, "show_on_fish", true);
    // Support for MMAPI Mod Configs [https://www.nexusmods.com/fieldsofmistria/mods/779]
    _cfg[$ "__friendly_names"] = {
      show_on_crops: " Show Seasons on Crops",
      show_on_bugs: "Show Seasons on Bugs",
      show_on_fish: "Show Seasons on Fish"
    };

    mmapi_config_write("season_in_tooltip", SEASON_IN_TOOLTIP_CONFIG_VERSION, _cfg);
  } catch (_e) {
    mmapi_warn_rate_limited("season_in_tooltip.config", "season_in_tooltip", "config load failed, using defaults: " + string(_e));
  }

  _rt.config = _cfg;

  return _cfg;
}

function season_in_tooltip_menu_opened(_ctx) {
  try {
    var _menu = _ctx.menu;
    if (_menu == undefined || _menu[$ "type"] != Menu.Popup) return;

    var _rt = __season_in_tooltip_runtime();
    _rt.pending_tooltip = _menu;

    if (_menu[$ "backplate"] == undefined) return;
    var _probe = ANCHOR.positional(_menu.backplate)
                       .set_size(1, 1);
    _probe.set_think_callback(season_in_tooltip_probe_tick, [_probe, _menu]);
  } catch (_e) {
    mmapi_warn_rate_limited("season_in_tooltip.menu_opened", "season_in_tooltip", "menu_opened failed: " + string(_e));
  }
}

function season_in_tooltip_probe_tick(_probe, _menu) {
  try {
    if (_probe.freed || _probe.blackboard.contains_key("__season_in_tooltip")) return;

    if (_menu[$ "is_tooltip"] != true) {
      if (_menu[$ "spawned"] == true) {
        _probe.board_set("__season_in_tooltip", true);
      }
      return;
    }

    if (_menu[$ "item"] == undefined || _menu.spawned != true) return;

    _probe.board_set("__season_in_tooltip", true);
    season_in_tooltip_decorate(_menu);
  } catch (_e) {
    mmapi_warn_rate_limited("season_in_tooltip.probe", "season_in_tooltip", "probe failed: " + string(_e));
  }
}

function season_in_tooltip_decorate(_menu) {
  var _item = _menu.item;
  var _inner = _menu.backplate.get_width() - (SEASON_IN_TOOLTIP_PAD * 2);

  var _hab = season_in_tooltip_habitat(_item.item_id);
  if (_hab == undefined) return;

  _menu.add_height(SEASON_IN_TOOLTIP_LINE_H + SEASON_IN_TOOLTIP_BOTTOM_MARGIN);

  var _reserved = (_menu[$ "stat_root"] != undefined) ? SEASON_IN_TOOLTIP_STAT_ROOT_RESERVE : 0;
  var _container = ANCHOR.positional(_menu.backplate)
                         .set_align(Align.LeftIn, Align.BottomIn)
                         .set_xy(SEASON_IN_TOOLTIP_PAD, -(_reserved + 2))
                         .set_size(_inner, SEASON_IN_TOOLTIP_LINE_H);

  season_in_tooltip_render_habitat(_container, _hab);
}

function season_in_tooltip_render_habitat(_container, _hab) {
  var _xx = 0;
  var _order = ["spring", "summer", "fall", "winter"];
  for (var i = 0; i < array_length(_order); i++) {
      if (!array_contains(_hab.seasons, _order[i])) continue;
      var _spr = try_string_to_asset("spr_ui_journal_inventory_season_" + _order[i] + "_icon");
      if (_spr == undefined || _spr == -1) continue;
      ANCHOR.sprite(_container)
          .set_sprite(_spr)
          .set_align(Align.LeftIn, Align.TopIn)
          .set_xy(_xx, 0);
      _xx += SEASON_IN_TOOLTIP_ICON_STEP;
  }
}

function season_in_tooltip_habitat(_item_id) {
  var _cfg = season_in_tooltip_config();
  var _rt = __season_in_tooltip_runtime();

  if (_rt.season_cache == undefined) {
    _rt.season_cache = {};
  }

  var _key = string(_item_id);
  var _memo = _rt.season_cache[$ _key];

  if (_memo != undefined) return _memo.value;

  var _name = format("{ItemId}", _item_id);

  var _result = undefined;
  if (_cfg.show_on_crops) _result ??= season_in_tooltip_lookup_crop(_name);
  if (_cfg.show_on_bugs) _result ??= season_in_tooltip_lookup_bug(_name);
  if (_cfg.show_on_fish) _result ??= season_in_tooltip_lookup_fish(_name);

  _rt.season_cache[$ _key] = {value: _result};

  return _result;
}

function season_in_tooltip_lookup_crop(_name) {
  var _crops_and_forage = fiddle_get("items/other/crops_and_forage");
  var _c_f = _crops_and_forage[$ _name];

  if (_c_f == undefined) return undefined;

  var _rt = __season_in_tooltip_runtime();
  var _desc = (_rt.description_cache != undefined) ? _rt.description_cache[$ _name] : undefined;

  if (_desc == undefined) return undefined;

  var _order = ["spring", "summer", "fall", "winter"];
  var _seasons = [];

  for (var i = 0; i < array_length(_order); i++) {
    if (string_pos(_order[i], _desc) > 0) {
      array_push(_seasons, _order[i]);
    }
  }

  if (array_length(_seasons) == 0) _seasons = ["spring", "summer", "fall", "winter"];

  return {
    seasons: _seasons,
  };
}

function season_in_tooltip_lookup_bug(_name) {
  var _bugs = fiddle_get("bugs");
  var _bug = _bugs[$ _name];

  if (_bug == undefined) return undefined;

  var _dflt = _bugs[$ "default"];
  var _seasons = _bug[$ "seasons"] ?? _dflt[$ "seasons"];

  return {
    seasons: _seasons,
  };
}

function season_in_tooltip_lookup_fish(_name) {
  var _fish = fiddle_get("fish");
  var _dflt = _fish[$ "default"];
  var _fish_keys = struct_get_names(_fish);
  var _seasons = undefined;
  var _matched = false;

  for (var i = 0; i < array_length(_fish_keys); i++) {
    var _fkey = _fish_keys[i];
    if (_fkey == "default") continue;
    var _entry = _fish[$ _fkey];
    var _item_ref = _entry[$ "item"] ?? _dflt[$ "item"];
    var _item_name = (_item_ref == "<..>") ? _fkey : _item_ref;
    if (_item_name != _name) continue;

    _matched = true;

    var _s = _entry[$ "seasons"] ?? _dflt[$ "seasons"];
    if (_s == false || !is_array(_s)) {
      _seasons = ["spring", "summer", "fall", "winter"];
    } else {
      if (_seasons == undefined) _seasons = [];
      for (var j = 0; j < array_length(_s); j++) {
        if (!array_contains(_seasons, _s[j])) {
          array_push(_seasons, _s[j]);
        }
      }
    }
  }

  if (!_matched) return undefined;

  return {
    seasons: _seasons ?? ["spring", "summer", "fall", "winter"],
  };
}

mmapi_mod_declare("season_in_tooltip", "1.0.0");
season_in_tooltip_callbacks();
