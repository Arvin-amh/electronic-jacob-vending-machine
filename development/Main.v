module main(
    input clk,
    input reset,
    input user_confirm,
    input user_confirmBuy,
    input admin_ready,
    input admin_confirm_restock,
    input [1:0] user_id,
    input [1:0] user_pass,
    input [6:0] user_loc,
    input [2:0] admin_pass,
    input [6:0] admin_loc,
    output [4:0] user_SEG_SEL,
    output [7:0] user_SEG_DATA,
    output [4:0] admin_SEG_SEL,
    output [7:0] admin_SEG_DATA,
    output user_mode_led,
    output admin_mode_led,
    output buzzer,
    output [3:0] item_cap
);

    // Internal signals
    wire [3:0] user_item_cap;
    wire [3:0] admin_item_cap;

    // Instantiate the User module
    User user_module (
        .clk(clk),
        .reset(reset),
        .user_mode_led(user_mode_led),
        .buzzer(buzzer),
        .user(user_id),
        .pass(user_pass),
        .loc(user_loc),
        .confirm(user_confirm),
        .confirmBuy(user_confirmBuy),
        .item_cap(user_item_cap),
        .SEG_SEL(user_SEG_SEL),
        .SEG_DATA(user_SEG_DATA)
    );

    // Instantiate the Admin module
    Admin admin_module (
        .clk(clk),
        .reset(reset),
        .ready(admin_ready),
        .confirm_restock(admin_confirm_restock),
        .entered_pass(admin_pass),
        .loc(admin_loc),
        .admin_mode_led(admin_mode_led),
        .SEG_SEL(admin_SEG_SEL),
        .SEG_DATA(admin_SEG_DATA)
    );

    // Tie the item_cap output to the user_item_cap output
    assign item_cap = user_item_cap;
    initial begin 
        for (i = 0; i < 100; i = i + 1) begin
            item_capacities[i] = 4'd0;
        end
    end

endmodule
