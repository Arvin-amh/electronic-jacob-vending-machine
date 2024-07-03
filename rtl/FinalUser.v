`timescale 1 ns/1 ns

module full_adder (
input a ,
input b ,
input ci ,
output s ,
output co
);

assign s = a ^ b ^ ci;
assign co = (a & b) | (ci & (a | b));

endmodule

module add_sub (
input a ,
input b ,
input cin ,
input sel ,
output sum ,
output cout
);
wire new_b;
assign new_b = b ^ sel;
full_adder FA(a, new_b, cin, sum, cout);

endmodule
`timescale 1 ns/1 ns

module adder_subtractor_4bit (
input [3:0] A ,
input [3:0] B ,
input sel , // 0: add, 1: subtract
output [3:0] S ,
output cout
);

wire C_1;
add_sub AS0(A[0], B[0], sel, sel, S[0], C_1);
wire C_2;
add_sub AS1(A[1], B[1], C_1, sel, S[1], C_2);
wire C_3;
add_sub AS2(A[2], B[2], C_2, sel, S[2], C_3);

add_sub AS3(A[3], B[3], C_3, sel, S[3], cout);

endmodule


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
            default: SEG_DATA = 8'b11111111;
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
    output reg [4:0] SEG_SEL,
    output reg [7:0] SEG_DATA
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
    wire [3:0] tmp;
    wire tmp2;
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
        current_state = USER_SELECT;
    end

    adder_subtractor_4bit fuck(.A(item_capacities[selected_item]), .B(4'b0001), .sel(1'b1), .S(tmp), .cout(tmp2));

    wire [7:0] seg_data1, seg_data2, seg_data3, seg_data4;
    wire [4:0] seg_sel1, seg_sel2, seg_sel3, seg_sel4;
    wire [15:0] subtract_result;

    reg [3:0] active_seg;
    reg [1:0] mux_counter; // Counter for multiplexing

     sevsag s1(.a(s1a), .segsel(5'b01000), .enable(active_seg == 4'b0001), .SEG_SEL(seg_sel1), .SEG_DATA(seg_data1));
    sevsag s2(.a(s2a), .segsel(5'b00100), .enable(active_seg == 4'b0010), .SEG_SEL(seg_sel2), .SEG_DATA(seg_data2));
    sevsag s3(.a(s3a), .segsel(5'b00010), .enable(active_seg == 4'b0100), .SEG_SEL(seg_sel3), .SEG_DATA(seg_data3));
    sevsag s4(.a(s4a), .segsel(5'b00001), .enable(active_seg == 4'b1000), .SEG_SEL(seg_sel4), .SEG_DATA(seg_data4));

    // Multiplexing logic
    always @(posedge clk) begin
        if (reset) begin
            mux_counter <= 2'b00;
        end else begin
            mux_counter <= mux_counter + 1;
        end
    end

    always @(*) begin
        case (mux_counter)
            2'b00: begin
                active_seg = 4'b0001;
                SEG_SEL = seg_sel1;
                SEG_DATA = seg_data1;
            end
            2'b01: begin
                active_seg = 4'b0010;
                SEG_SEL = seg_sel2;
                SEG_DATA = seg_data2;
            end
            2'b10: begin
                active_seg = 4'b0100;
                SEG_SEL = seg_sel3;
                SEG_DATA = seg_data3;
            end
            2'b11: begin
                active_seg = 4'b1000;
                SEG_SEL = seg_sel4;
                SEG_DATA = seg_data4;
            end
        endcase
    end


    bcd_subtractor_16bit subtractor(
        .bcd1(user_balance),
        .bcd2(item_price),
        .bcd_result(subtract_result)
    );

    // Sequential state transition
    always @(posedge clk) begin
        current_state <= next_state;
    end

    initial begin
        user_mode_led = 1'b0;
        buzzer = 1'b0;
        active_seg <= 4'b0000;
    end

    // Combinational logic for next state and outputs
    always @(*) begin
buzzer = 1'b0;
        case (current_state)
            USER_SELECT: begin
                buzzer = 1'b1;
                user_mode_led = 1'b1;
                selected_user = user;
next_state = USER_VALIDATE;
            end

            USER_VALIDATE: begin
                user_mode_led = 1'b0;
buzzer =1'b1;
                if (selected_user == USER_1_ID && pass == 2'b00)begin
user_balance = USER_1_BAL;
next_state = USER_BALANCE;end
else if (selected_user == USER_2_ID && pass == 2'b01)begin
user_balance = USER_2_BAL;
next_state = USER_BALANCE;end
                else if (selected_user == USER_3_ID && pass == 2'b10) begin
user_balance = USER_3_BAL;
next_state = USER_BALANCE;
end
else begin
buzzer = 1'b0;
                    next_state = USER_ERROR;
                end
            end

            USER_ERROR: begin
                buzzer = 1'b0;
                if (error_timer < 20'd3000) // 3-second error timer
                    error_timer = error_timer + 1;
                else begin
                    error_timer = 0;
                    next_state = USER_SELECT;
                end
            end

            USER_BALANCE: begin
                user_mode_led = 1'b1;
                s1a <= user_balance[15:12]; // Most significant digit
                s2a <= user_balance[11:8];
                s3a <= user_balance[7:4];
                s4a <= user_balance[3:0]; // Least significant digit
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
                item_capacities[selected_item] <= tmp;
                next_state = ITEM_SELECT;
            end

            default: next_state = USER_SELECT;
        endcase
    end
endmodule