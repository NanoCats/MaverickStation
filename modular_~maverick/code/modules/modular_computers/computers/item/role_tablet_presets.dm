// Engineers start with AmpCheck on their PDAs. Anyone with engineering access can
// still download it from the NTNet store.

/obj/item/modular_computer/pda/crew/heads/ce/install_default_programs()
	..()
	store_file(new /datum/computer_file/program/power_monitor)

/obj/item/modular_computer/pda/crew/engineering/install_default_programs()
	..()
	store_file(new /datum/computer_file/program/power_monitor)
