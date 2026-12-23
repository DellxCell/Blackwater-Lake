// Blackwater Lake 1.1: Cursed Survival at the lake through Kronos' own Cursed
// Survival script, without changing any Kronos file. Kronos arms Mayhem and
// Save & Quit only for its own 16 rows, and decides once, in csm_survival's
// autoexec, from the location setting (POI dvar). A Blackwater Cursed start is
// armed in the menu as Kronos' Ashwood Cursed row and marked with the route dvar
// 0x4bd1a7c0e93f2b56; the POI dvar stays zone_lakefront, so the loading screen is
// Blackwater's. This script runs that autoexec itself (0.3.1 showed it runs
// first: route_result helper_ran_csm, fresh_context_ready) with the POI dvar
// reading ashwood only for that call, then sets the lake again before Survival
// main builds the POI. Kronos' guard level.var_11c90d8820dc7f81 stops its autoexec
// from running twice.
// Routes: "mayhem" (Mayhem relic), "cursed" (1.1: no relic, so the match can be
// saved), "resume" (1.1: a saved lake match; Kronos reads its own
// kronos/csm_checkpoint file and brings Mayhem back if the match had it), and
// "restart" (1.1: the same match restarted, seen from Kronos' own record of it).
// This script is separate so that, should a Kronos update rename that function,
// only Mayhem and Cursed Survival saves stop working.
#using script_7b40423219e7a186;

autoexec bwl_csm_route()
{
    if ( getdvar( "mapname" ) != "zm_sat_firefly" && getdvar( "ui_mapname" ) != "zm_sat_firefly" )
        return;
    level.bwl_route_start = getdvar( @"hash_4bd1a7c0e93f2b56", "" );
    level.bwl_route_poi_before = getdvar( @"hash_dddf7dca1a52e591", "null" );
    if ( level.bwl_route_start != "mayhem" && level.bwl_route_start != "cursed" && level.bwl_route_start != "resume" )
    {
        if ( !bwl_csm_restarted() )
            return;
        level.bwl_route_start = "restart";
    }
    if ( level.bwl_route_poi_before != "zone_lakefront" && level.bwl_route_poi_before != "ashwood" )
        return;
    // A resumed Survival match has nothing for Kronos' Cursed Survival script.
    if ( level.bwl_route_start == "resume" && getdvar( @"hash_da1eb79d992f0e28", "" ) != "zm_rb_r_mod_survival" )
    {
        setdvar( @"hash_4bd1a7c0e93f2b56", "used" );
        level.bwl_route_result = "survival_resume";
        return;
    }
    level.bwl_route_helper = 1;
    level.bwl_route_helper_csm_before = isdefined( level.var_11c90d8820dc7f81 ) ? 1 : 0;
    if ( !level.bwl_route_helper_csm_before )
    {
        // A resumed lake match has the lake's own save slot, and Kronos' script
        // only goes on with Ashes'. The game reads the save file once, at the
        // first question about it: ask that first, then name Ashes' slot for
        // this call only.
        level.bwl_route_own_slot = getdvar( @"hash_a29c4a22748b998f", "" ) == "blackwater_lake" ? 1 : 0;
        if ( level.bwl_route_own_slot )
        {
            level.bwl_route_save_loaded = function_8eee0591fd5c5449() ? 1 : 0;
            setdvar( @"hash_a29c4a22748b998f", "zm_sat_firefly" );
        }
        setdvar( @"hash_dddf7dca1a52e591", "ashwood" );
        namespace_72f24af86aefd63a::function_5c2fcf9dda67fce4();
        if ( level.bwl_route_own_slot )
            setdvar( @"hash_a29c4a22748b998f", "blackwater_lake" );
        level.bwl_route_result = "helper_ran_csm";
    }
    else
        level.bwl_route_result = "csm_ran_first";
    setdvar( @"hash_dddf7dca1a52e591", "zone_lakefront" );
    setdvar( @"hash_4bd1a7c0e93f2b56", "used" );
    level.bwl_route_helper_csm_status = getdvar( @"hash_ed9b0e46d505c12f", "null" );
    level.bwl_route_helper_session = isdefined( level.var_7d6dd80d20d65e17 ) ? 1 : 0;
    level.bwl_route_poi_after = getdvar( @"hash_dddf7dca1a52e591", "null" );
    level.bwl_route_poi_defined = isdefined( level.var_a76045f3136660f9 ) ? 1 : 0;
}

// Kronos' own test for a restarted match (nothing newly armed, same map and
// load token as the last one it set up), for a match it holds as Ashwood while
// the location setting reads the lake. Its real Ashwood rows read ashwood.
function bwl_csm_restarted()
{
    return level.bwl_route_poi_before == "zone_lakefront" &&
        getdvar( @"hash_da1eb79d992f0e28", "" ) == "zm_rb_r_mod_survival" &&
        getdvarint( @"hash_4df930eb0fd35efc", 0 ) != 1 &&
        getdvarint( @"hash_4be288765283c574", 0 ) == 1 &&
        getdvar( @"hash_6277c0fb7148f4fc", "" ) == "zm_sat_firefly" &&
        getdvar( @"hash_bff510fa3f524086", "" ) == "ashwood" &&
        getdvar( @"hash_514a6ae7e5a1e22a", "" ) != "" &&
        getdvar( @"hash_514a6ae7e5a1e22a", "" ) == getdvar( @"hash_89cdd504cc46b123", "" );
}
