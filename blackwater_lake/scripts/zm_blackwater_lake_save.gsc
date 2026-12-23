// Blackwater Lake 1.1: Save & Quit, in the lake's own save file. Kronos keeps
// one saved game per map, so a lake save and an Ashes of the Damned save would
// replace each other. Kronos writes and reads the file that its save slot
// setting (0xa29c4a22748b998f) names: a lake match is saved as "blackwater_lake",
// kronos/saves/blackwater_lake.json, next to Ashes' own zm_sat_firefly.json.
// The match itself always runs in the game's own mode and saves that mode.
// After a restart Kronos looks for the saves of its own maps only. Ours is
// remembered as "blackwater_lake=<word>" in kronos_bo6_var, which Kronos' own
// menu script keeps in kronos/bo6/picks.json. The word is survival, cursed,
// survival_power or cursed_power: the native save does not know the lake's own
// pump and lever. zm_blackwater_lake_post.lua lists and resumes it from there.
// A new lake match has Ashes' slot, as Kronos sets it, until it is saved. A
// resumed one has the lake's, so that nothing can load the Ashes save into it.
// Survival and Cursed Survival both end in the same native callback
// ("save_and_end_game"); it is called unchanged from bwl_save_commit.
// Nothing here uses a Kronos script, so a Kronos update cannot unlink it.

autoexec bwl_save_register()
{
    if ( getdvar( "mapname" ) != "zm_sat_firefly" && getdvar( "ui_mapname" ) != "zm_sat_firefly" )
        return;
    level.bwl_save_calls = 0;
    level.bwl_save_mode = "";
    level.bwl_save_word = "none";
    level.bwl_save_before = "";
    level.bwl_save_filled = 0;
    level.bwl_save_status = "waiting";
    level.bwl_save_poi_wait = 0;
    level.bwl_save_poi_restores = 0;
    level.bwl_save_slot = getdvar( @"hash_a29c4a22748b998f", "" );
    // Read by the mod's Lua: "0" nothing to save yet, "1" ready, other: no save.
    setdvar( @"blackwater_lake_save_ready", "off" );
    level thread bwl_save_watch();
}

function bwl_save_ready()
{
    return isdefined( level.var_2e516cf97e871b87 ) &&
        isdefined( level.var_2e516cf97e871b87[ "save_and_end_game" ] ) &&
        isdefined( level.var_2e516cf97e871b87[ "save_and_end_game" ][ 0 ] );
}

function bwl_save_watch()
{
    level endon( #"game_ended" );
    level.bwl_save_wait = 0;
    while ( level.bwl_save_wait < 480 && ( !isdefined( level.var_a76045f3136660f9 ) || !bwl_save_ready() ) )
    {
        level.bwl_save_wait++;
        wait 0.25;
    }
    // The location Survival built, not the setting: stock Ashes matches stop here.
    if ( !isdefined( level.var_a76045f3136660f9 ) || level.var_a76045f3136660f9 != "zone_lakefront" )
        return;
    if ( !bwl_save_ready() )
    {
        level.bwl_save_status = "native_callback_missing";
        bwl_save_record();
        return;
    }
    // Kronos' Cursed Survival save accepts exactly one callback here, so the
    // native one is replaced in place and called from bwl_save_commit.
    level.bwl_save_original = level.var_2e516cf97e871b87[ "save_and_end_game" ][ 0 ];
    level.var_2e516cf97e871b87[ "save_and_end_game" ][ 0 ] = &bwl_save_commit;
    if ( level.var_2e516cf97e871b87[ "save_and_end_game" ][ 0 ] != &bwl_save_commit )
    {
        level.bwl_save_status = "hook_rejected";
        bwl_save_record();
        return;
    }
    level.bwl_save_status = "ready";
    setdvar( @"blackwater_lake_save_ready", "0" );
    bwl_save_record();
    while ( true )
    {
        bwl_save_poi_guard();
        if ( !level.bwl_save_filled && bwl_save_has_round() )
        {
            level.bwl_save_filled = 1;
            setdvar( @"blackwater_lake_save_ready", "1" );
            bwl_save_record();
        }
        wait 0.25;
    }
}

// The game fills its save when a round ends. A save before that is an empty
// file, and it would replace a good one. The same test as Kronos' own Cursed
// Survival save. A resumed match has the save it was started from.
function bwl_save_has_round()
{
    if ( !function_fadc83555f3e1fe8() )
        return false;
    saved_round = function_bf58d097edbbe69a( "save", "round_num" );
    return isdefined( saved_round ) && saved_round >= 1;
}

// Kronos' Cursed Survival save checks that the location setting still reads
// Ashwood, the row it was armed as, and that the save slot is Ashes'. The Lua
// sets both just before it asks for a save. If Kronos then refuses the save,
// they are set back here.
function bwl_save_poi_guard()
{
    // The second part: a request Kronos has not answered yet.
    if ( getdvar( @"hash_dddf7dca1a52e591", "null" ) != "ashwood" ||
         getdvarint( @"hash_3542944c39af6cb2", 0 ) > 0 &&
         getdvarint( @"hash_3542944c39af6cb2", 0 ) != getdvarint( @"hash_22e2fd409b215382", 0 ) )
    {
        level.bwl_save_poi_wait = 0;
        return;
    }
    level.bwl_save_poi_wait++;
    if ( level.bwl_save_poi_wait < 6 )
        return;
    level.bwl_save_poi_wait = 0;
    level.bwl_save_poi_restores++;
    bwl_save_release();
    bwl_save_record();
}

// The match goes on: the lake's location and the slot it was started with.
function bwl_save_release()
{
    setdvar( @"hash_a29c4a22748b998f", level.bwl_save_slot );
    setdvar( @"hash_dddf7dca1a52e591", "zone_lakefront" );
}

function bwl_save_powered()
{
    if ( isdefined( level.bwl_saved_power ) && level.bwl_saved_power )
        return true;
    return isdefined( level.bwl_lake ) && isdefined( level.bwl_lake.stage ) &&
        ( level.bwl_lake.stage == "powering" || level.bwl_lake.stage == "power_on" || level.bwl_lake.stage == "fallback" );
}

// The word of the lake save in Kronos' list, "" without one.
function bwl_save_listed()
{
    entries = strtok( getdvar( "kronos_bo6_var", "" ), ";" );
    for ( i = 0; i < entries.size; i++ )
    {
        words = strtok( entries[ i ], "=" );
        if ( words.size == 2 && words[ 0 ] == "blackwater_lake" )
            return words[ 1 ];
    }
    return "";
}

// Our entry goes last, because Kronos cuts a full list from the front. Every
// other entry stays as it is. An empty word takes ours out.
function bwl_save_list( word )
{
    entries = strtok( getdvar( "kronos_bo6_var", "" ), ";" );
    text = "";
    for ( i = 0; i < entries.size; i++ )
    {
        words = strtok( entries[ i ], "=" );
        if ( words.size < 1 || words[ 0 ] != "blackwater_lake" )
            text = text + entries[ i ] + ";";
    }
    if ( word != "" )
        text = text + "blackwater_lake=" + word + ";";
    setdvar( "kronos_bo6_var", text );
}

function bwl_save_commit( value )
{
    level.bwl_save_calls++;
    level.bwl_save_mode = getdvar( @"hash_da1eb79d992f0e28", "" );
    word = "";
    if ( level.bwl_save_mode == "zm_rb_survival" )
        word = "survival";
    if ( level.bwl_save_mode == "zm_rb_r_mod_survival" )
        word = "cursed";
    if ( word == "" || !bwl_save_has_round() )
    {
        // The Lua does not ask for a save here; should something else do it,
        // the match goes on and the lake's last save stays as it is.
        level.bwl_save_status = word == "" ? "refused_unknown_mode" : "refused_nothing_to_save";
        bwl_save_release();
        bwl_save_record();
        return;
    }
    if ( bwl_save_powered() )
        word = word + "_power";
    level.bwl_save_before = bwl_save_listed();
    level.bwl_save_word = word;
    bwl_save_list( word );
    setdvar( @"hash_dddf7dca1a52e591", "zone_lakefront" );
    setdvar( @"hash_a29c4a22748b998f", "blackwater_lake" );
    if ( getdvar( @"hash_a29c4a22748b998f", "" ) != "blackwater_lake" || bwl_save_listed() != word )
    {
        level.bwl_save_status = "refused_no_own_slot";
        bwl_save_undo();
        return;
    }
    self [[ level.bwl_save_original ]]( value );
    level.bwl_save_status = "native_save_called";
    bwl_save_record();
    level thread bwl_save_settle();
}

function bwl_save_undo()
{
    bwl_save_list( level.bwl_save_before );
    bwl_save_release();
    bwl_save_record();
}

// The native save sets both of these as soon as it accepts. If neither is set,
// nothing was written and the match goes on.
function bwl_save_settle()
{
    wait 1;
    if ( level.var_e3805050a2c5f924 || level.var_c5c2570873b080b2 )
    {
        level.bwl_save_status = "saved_match_ending";
        bwl_save_record();
        return;
    }
    level.bwl_save_status = "native_save_refused";
    bwl_save_undo();
}

function bwl_save_record()
{
    nengine_store_set( "blackwater_lake", "save_status", level.bwl_save_status );
    nengine_store_set( "blackwater_lake", "save_calls", level.bwl_save_calls );
    nengine_store_set( "blackwater_lake", "save_filled", level.bwl_save_filled );
    nengine_store_set( "blackwater_lake", "save_mode_seen", level.bwl_save_mode == "" ? "none" : level.bwl_save_mode );
    nengine_store_set( "blackwater_lake", "save_word", level.bwl_save_word );
    nengine_store_set( "blackwater_lake", "save_listed", bwl_save_listed() == "" ? "none" : bwl_save_listed() );
    nengine_store_set( "blackwater_lake", "save_slot_start", level.bwl_save_slot == "" ? "none" : level.bwl_save_slot );
    nengine_store_set( "blackwater_lake", "save_slot_now", getdvar( @"hash_a29c4a22748b998f", "none" ) );
    nengine_store_set( "blackwater_lake", "save_ashes_mode", getdvar( @"hash_8edb5112575b1bf7", "none" ) );
    nengine_store_set( "blackwater_lake", "save_context_mode", getdvar( @"hash_da1eb79d992f0e28", "none" ) );
    nengine_store_set( "blackwater_lake", "save_load", getdvar( @"hash_89cdd504cc46b123", "none" ) );
    nengine_store_set( "blackwater_lake", "save_poi_restores", level.bwl_save_poi_restores );
    nengine_store_set( "blackwater_lake", "save_csm_status", getdvar( @"hash_ed9b0e46d505c12f", "none" ) );
    nengine_store_set( "blackwater_lake", "save_route", isdefined( level.bwl_route_start ) && level.bwl_route_start != "" ? level.bwl_route_start : "none" );
    nengine_store_set( "blackwater_lake", "saved_power", isdefined( level.bwl_saved_power ) ? level.bwl_saved_power : -1 );
    nengine_store_save( "blackwater_lake", "runtime" );
}
