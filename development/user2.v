`timescale 1ns / 1ps
module bcd_subtractor_16bit (
    input [15:0] bcd1, // 16-bit BCD input 1 (4 BCD digits)
    input [15:0] bcd2, // 16-bit BCD input 2 (4 BCD digits)
    output reg [15:0] bcd_result // 16-bit BCD result (4 BCD digits)
);

    reg [4:0] bcd1_digit0, bcd1_digit1, bcd1_digit2, bcd1_digit3;
    reg [4:0] bcd2_digit0, bcd2_digit1, bcd2_digit2, bcd2_digit3;
    reg [4:0] result_digit0, result_digit1, result_digit2, result_digit3;
    reg borrow;

    always @(*) begin
        // Initialize borrow
        borrow = 0;

        // Split the 16-bit BCD inputs into 4 BCD digits each
        bcd1_digit0 = {1'b0, bcd1[3:0]};
        bcd1_digit1 = {1'b0, bcd1[7:4]};
        bcd1_digit2 = {1'b0, bcd1[11:8]};
        bcd1_digit3 = {1'b0, bcd1[15:12]};

        bcd2_digit0 = {1'b0, bcd2[3:0]};
        bcd2_digit1 = {1'b0, bcd2[7:4]};
        bcd2_digit2 = {1'b0, bcd2[11:8]};
        bcd2_digit3 = {1'b0, bcd2[15:12]};

        // Subtract each BCD digit, starting from the least significant digit
        if (bcd1_digit0 < bcd2_digit0 + borrow) begin
            result_digit0 = bcd1_digit0 + 10 - bcd2_digit0 - borrow;
            borrow = 1;
        end else begin
            result_digit0 = bcd1_digit0 - bcd2_digit0 - borrow;
            borrow = 0;
        end

        if (bcd1_digit1 < bcd2_digit1 + borrow) begin
            result_digit1 = bcd1_digit1 + 10 - bcd2_digit1 - borrow;
            borrow = 1;
        end else begin
            result_digit1 = bcd1_digit1 - bcd2_digit1 - borrow;
            borrow = 0;
        end

        if (bcd1_digit2 < bcd2_digit2 + borrow) begin
            result_digit2 = bcd1_digit2 + 10 - bcd2_digit2 - borrow;
            borrow = 1;
        end else begin
            result_digit2 = bcd1_digit2 - bcd2_digit2 - borrow;
            borrow = 0;
        end

        if (bcd1_digit3 < bcd2_digit3 + borrow) begin
            result_digit3 = bcd1_digit3 + 10 - bcd2_digit3 - borrow;
            borrow = 1;
        end else begin
            result_digit3 = bcd1_digit3 - bcd2_digit3 - borrow;
            borrow = 0;
        end

        // Combine the result digits into a single 16-bit BCD result
        bcd_result[3:0] = result_digit0[3:0];
        bcd_result[7:4] = result_digit1[3:0];
        bcd_result[11:8] = result_digit2[3:0];
        bcd_result[15:12] = result_digit3[3:0];
    end

endmodule

module sevsag(
    input [3:0] a,
    input [4:0] segsel,
    input enable,
    output reg [4:0] SEG_SEL,
    output reg [7:0] SEG_DATA
);

always @(*) begin
    if (enable) begin
        SEG_SEL = segsel;
        case(a)
            4'b0000: SEG_DATA = 8'b01111111;
            4'b0001: SEG_DATA = 8'b00000110;
            4'b0010: SEG_DATA = 8'b01011011;
            4'b0011: SEG_DATA = 8'b01001111;
            4'b0100: SEG_DATA = 8'b01100110;
            4'b0101: SEG_DATA = 8'b01101101;
            4'b0110: SEG_DATA = 8'b01111101;
            4'b0111: SEG_DATA = 8'b00000111;
            // Add remaining cases for other values of 'a' if necessary
            default: SEG_DATA = 8'b00000000;
        endcase
    end else begin
        SEG_SEL = 5'b00000;
        SEG_DATA = 8'b00000000;
    end
end

endmodule

module User(
    input clk,
    input reset,
    output reg user_mode_led,
    output reg buzzer,
    input [1:0] user,
    input [1:0] pass,
    input [6:0] loc,
    input confirm,
    input confirmBuy,
    output reg [3:0] item_cap,
    output [4:0] SEG_SEL,
    output [7:0] SEG_DATA
);

    // State declaration using parameters
    parameter USER_SELECT       = 3'b000;
    parameter USER_VALIDATE     = 3'b001;
    parameter USER_ERROR        = 3'b010;
    parameter USER_BALANCE      = 3'b011;
    parameter ITEM_SELECT       = 3'b100;
    parameter ITEM_VALIDATE     = 3'b101;
    parameter PURCHASE_CONFIRM  = 3'b110;
    parameter PURCHASE_COMPLETE = 3'b111;

    // State variables
    reg [2:0] current_state, next_state;

    // User IDs and balances
    localparam USER_1_ID = 2'b00;
    localparam USER_2_ID = 2'b01;
    localparam USER_3_ID = 2'b10;
    localparam USER_1_BAL = 16'b0111000000000000;
    localparam USER_2_BAL = 16'b0101000000000000;
    localparam USER_3_BAL = 16'b0011000000000000;

    // Variables to hold user ID, balance, item number, and item count
    reg [1:0] selected_user;
    reg [15:0] user_balance;
    reg [6:0] selected_item;
    reg [15:0] item_price; // Variable to hold the item price

    // Timer for error indication (3 seconds)
    reg [19:0] error_timer; // Adjusted to match 20-bit width for 3-second timer

    // Item capacities
    reg [3:0] item_capacities [99:0]; // Assuming a maximum of 100 items
    // Initialize item capacities to 0
    integer i;
    reg [3:0] s1a;
    reg [3:0] s2a;
    reg [3:0] s3a;
    reg [3:0] s4a;
    initial begin
        for (i = 0; i < 100; i = i + 1) begin
            item_capacities[i] = 4'd0;
        end
        s1a = 4'b0000;
        s2a = 4'b0000;
        s3a = 4'b0000;
        s4a = 4'b0000;
 selected_item = 7'b0000000;
    end

    wire [7:0] seg_data1, seg_data2, seg_data3, seg_data4;
    wire [4:0] seg_sel1, seg_sel2, seg_sel3, seg_sel4;
    wire [15:0] subtract_result;

    reg [3:0] active_seg;

    sevsag s1(.a(s1a), .segsel(5'b01000), .enable(active_seg == 4'b0001), .SEG_SEL(seg_sel1), .SEG_DATA(seg_data1));
    sevsag s2(.a(s2a), .segsel(5'b00100), .enable(active_seg == 4'b0010), .SEG_SEL(seg_sel2), .SEG_DATA(seg_data2));
    sevsag s3(.a(s3a), .segsel(5'b00010), .enable(active_seg == 4'b0100), .SEG_SEL(seg_sel3), .SEG_DATA(seg_data3));
    sevsag s4(.a(s4a), .segsel(5'b00001), .enable(active_seg == 4'b1000), .SEG_SEL(seg_sel4), .SEG_DATA(seg_data4));

    // Multiplexing logic
    assign SEG_SEL = (active_seg == 4'b0001) ? seg_sel1 :
                     (active_seg == 4'b0010) ? seg_sel2 :
                     (active_seg == 4'b0100) ? seg_sel3 : seg_sel4;

    assign SEG_DATA = (active_seg == 4'b0001) ? seg_data1 :
                      (active_seg == 4'b0010) ? seg_data2 :
                      (active_seg == 4'b0100) ? seg_data3 : seg_data4;

    bcd_subtractor_16bit subtractor(
        .bcd1(user_balance),
        .bcd2(item_price),
        .bcd_result(subtract_result)
    );

    // Sequential state transition
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            current_state <= USER_SELECT;
            user_mode_led <= 1'b0;
            buzzer <= 1'b0;
            active_seg <= 4'b0000;
            selected_user <= 2'b00;
            user_balance <= 16'b0;
            error_timer <= 20'b0;
            s1a <= 4'b0000;
            s2a <= 4'b0000;
            s3a <= 4'b0000;
            s4a <= 4'b0000;
            selected_item <= 7'b0;
            item_cap <= 4'b0;
            item_price <= 16'b0;
        end else begin
            current_state <= next_state;
        end
    end
    // Combinational logic for next state and outputs
    always @(*) begin
        // Default values
        next_state = current_state;
        user_mode_led = 1'b0;
        buzzer = 1'b0;
        active_seg = 4'b0000;

        case (current_state)
            USER_SELECT: begin
                user_mode_led = 1'b1;
                selected_user = user;
                next_state = USER_VALIDATE;
            end

            USER_VALIDATE: begin
                user_mode_led = 1'b1;
                if ((selected_user == USER_1_ID && pass == 2'b00) ||
                    (selected_user == USER_2_ID && pass == 2'b01) ||
                    (selected_user == USER_3_ID && pass == 2'b10)) begin
                    if (selected_user == USER_1_ID)
                        user_balance = USER_1_BAL;
                    else if (selected_user == USER_2_ID)
                        user_balance = USER_2_BAL;
                    else if (selected_user == USER_3_ID)
                        user_balance = USER_3_BAL;

                    next_state = USER_BALANCE;
                end else begin
                    buzzer = 1'b1;
                    next_state = USER_ERROR;
                end
            end

            USER_ERROR: begin
                buzzer = 1'b1;
                if (error_timer < 20'd3000) // 3-second error timer
                    error_timer = error_timer + 1;
                else begin
                    error_timer = 0;
                    next_state = USER_SELECT;
                end
            end

            USER_BALANCE: begin
                user_mode_led = 1'b1;
                s1a = user_balance[15:12]; // Most significant digit
                s2a = user_balance[11:8];
                s3a = user_balance[7:4];
                s4a = user_balance[3:0]; // Least significant digit
                active_seg = 4'b0001; // Show balance on first segment
                next_state = ITEM_SELECT;
            end

            ITEM_SELECT: begin
                user_mode_led = 1'b1;
                selected_item = loc;
                if (confirm) // C key for confirming item selection
                    next_state = ITEM_VALIDATE;
            end

            ITEM_VALIDATE: begin
                user_mode_led = 1'b1;
                if (selected_item >= 7'h11 && selected_item <= 7'h17)
                    item_price = 16'b1000010100000000;
                else if (selected_item >= 7'h21 && selected_item <= 7'h28)
                    item_price = 16'b0110101100000000;
                else if (selected_item >= 7'h31 && selected_item <= 7'h38)
                    item_price = 16'b0100111100000000;
                else if (selected_item >= 7'h41 && selected_item <= 7'h48)
                    item_price = 16'b0110011000000000;
                else if ((selected_item >= 7'h51 && selected_item <= 7'h58) || (selected_item >= 7'h61 && selected_item <= 7'h68))
                    item_price = 16'b0110110100000000;
                else
                    item_price = 0;

                // Check item availability and user balance
                if (user_balance >= item_price) begin
                    next_state = PURCHASE_CONFIRM;
                end else begin
                    next_state = USER_BALANCE;
                end
            end

            PURCHASE_CONFIRM: begin
                user_mode_led = 1'b1;
                if (confirmBuy) // D key for confirming purchase
                    next_state = PURCHASE_COMPLETE;
            end

            PURCHASE_COMPLETE: begin
                user_mode_led = 1'b1;
                // Update balance and inventory
                user_balance = subtract_result;
                item_capacities[selected_item] = item_capacities[selected_item] - 1;
                next_state = ITEM_SELECT;
            end

            default: next_state = USER_SELECT;
        endcase
    end
endmodule