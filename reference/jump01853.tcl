read_db $::env(INPUT_ODB)
set block [ord::get_db_block]
set tech [$block getTech]
set n [$block findNet _01853_]
set e [odb::new_dbWireEncoder]
$e begin [$n getWire]
proc path {layer x y a b} {
    global e tech
    $e newPath [$tech findLayer $layer] ROUTED
    $e addPoint $x $y
    $e addPoint $a $b
}
proc via {layer x y name} {
    global e tech
    $e newPath [$tech findLayer $layer] ROUTED
    $e addPoint $x $y
    $e addTechVia [$tech findVia $name]
}
path met1 336950 246670 337870 246670
path met2 337870 246500 337870 246670
path met3 337870 246500 340860 246500
path met4 340860 155380 340860 246500
path met3 340860 155380 403420 155380
path met4 403420 155380 404340 155380
path met3 404340 155380 412390 155380
path met2 412390 134810 412390 155380
via li1 336950 246670 L1M1_PR_MR
via met1 337870 246670 M1M2_PR
via met2 337870 246500 M2M3_PR
via met3 340860 246500 M3M4_PR
via met3 340860 155380 M3M4_PR
via met3 403420 155380 M3M4_PR
via met3 404340 155380 M3M4_PR
via met2 412390 155380 M2M3_PR
via met1 412390 134810 M1M2_PR
via li1 412390 134810 L1M1_PR_MR
$e end
write_def jump.def
write_db jump.odb
# Check the routed wires before antenna analysis changes their in-memory ordering.
drt::check_drc -output_file jump.drc
check_antennas -net _01853_ -verbose
