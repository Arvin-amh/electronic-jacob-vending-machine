# Electronic Jacob Vending Machine

A Verilog vending-machine controller with distinct shopper and administrator modes. The two controllers describe the state transitions behind buying an item and restocking inventory on an FPGA-style interface.

## What it does

- Takes shopper identity, access code, product selection and purchase confirmation as separate inputs to the user finite-state machine.
- Models a separate administrator sequence for access, item selection, and restocking.
- Drives multiplexed seven-segment outputs and status indicators, with helper logic for arithmetic and debouncing.
- Keeps earlier revisions of the user and administrator designs alongside the latest standalone controller snapshots.

## Repository layout

- `rtl/FinalUser.v` implements the shopper controller and its display and arithmetic helpers.
- `rtl/FinalAdmin.v` implements the administrator controller and its seven-segment helpers.
- `rtl/debounce.v` contains the separate button debounce module.
- `development/` contains earlier revisions, keypad and LCD experiments, and the draft top-level wiring.

## Check the standalone controllers

Install Icarus Verilog and run:

```sh
iverilog -g2012 -s User -t null rtl/FinalUser.v rtl/debounce.v
iverilog -g2012 -s Admin -t null rtl/FinalAdmin.v rtl/debounce.v
```

Compile the controllers individually. The draft top-level and earlier alternatives reuse module names and contain unfinished integration wiring. A board-specific pin assignment and bitstream are needed to run the design on hardware.
