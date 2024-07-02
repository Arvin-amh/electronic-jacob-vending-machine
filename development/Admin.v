`timescale 1ns / 1ps
module bcd_subtractor_16bit (
    input [15:0] bcd1, // 16-bit BCD input 1 (4 BCD digits)
    input [15:0] bcd2, // 16-bit BCD input 2 (4 BCD digits)
    output reg [15:0] bcd_result // 16-bit BCD result (4 BCD digits)
);

    reg [4:0] bcd1_digits [3:0]; // 4 BCD digits for bcd1
    reg [4:0] bcd2_digits [3:0]; // 4 BCD digits for bcd2
    reg [4:0] result_digits [3:0]; // 4 BCD digits for the result
    reg borrow; // Declare borrow variable

    integer i;

    always @(*) begin
        // Initialize borrow
        borrow = 0;

        // Split the 16-bit BCD inputs into 4 BCD digits each
        for (i = 0; i < 4; i = i + 1) begin
            bcd1_digits[i] = {1'b0, bcd1[4*i +: 4]};
            bcd2_digits[i] = {1'b0, bcd2[4*i +: 4]};
        end

        // Subtract each BCD digit, starting from the least significant digit
        for (i = 0; i < 4; i = i + 1) begin
            if (borrow == 1) begin
                if (bcd1_digits[i] == 0) begin
                    bcd1_digits[i] = 9;
                    borrow = 1;
                end else begin
                    bcd1_digits[i] = bcd1_digits[i] - 1;
                    borrow = 0;
                end
            end

            if (bcd1_digits[i] < bcd2_digits[i]) begin
                result_digits[i] = bcd1_digits[i] + 10 - bcd2_digits[i];
                borrow = 1;
            end else begin
                result_digits[i] = bcd1_digits[i] - bcd2_digits[i];
                borrow = 0;
            end
        end

        // Combine the result digits into a single 16-bit BCD result
        for (i = 0; i < 4; i = i + 1) begin
            bcd_result[4*i +: 4] = result_digits[i][3:0];
        end
    end

endmodule

module sevsag(
input [3:0]a,
input [4:0] segsel,
output [4:0] SEG_SEL,

output reg [7:0]SEG_DATA);

always @(a)

begin

case(a)

4'b0000:SEG_DATA = 8'b01111111;

4'b0001:SEG_DATA = 8'b00000110;

4'b0010:SEG_DATA = 8'b01011011;

4'b0011:SEG_DATA = 8'b01001111;

4'b0100:SEG_DATA = 8'b01100110;

4'b0101:SEG_DATA = 8'b01101101;

4'b0110:SEG_DATA = 8'b01111101;

4'b0111:SEG_DATA = 8'b00000111;

endcase
end
 assign SEG_SEL = segsel;
endmodule
module Admin(
    input clk,
    input reset,
    input ready,
    input confirm_restock,
    input [2:0] entered_pass,
    input [6:0] loc,
    output reg admin_mode_led,
    output [4:0] SEG_SEL,
    output [7:0] SEG_DATA
);

    // State declaration
    parameter ADMIN_INIT = 3'b000;
    parameter  ADMIN_ENTER = 3'b001;
    parameter    ADMIN_MODE = 3'b010;
    parameter   RESTOCKING =  3'b011;
    parameter   CONFIRM_RESTOCK = 3'b100;
    parameter   EXIT_ADMIN = 3'b101;
    parameter TIMEOUT = 3'b110;

    reg [2:0] current_state, next_state;

    // Admin password
    localparam ADMIN_PASS = 3'b010;
    reg [3:0] slot_number;
    reg [3:0] item_count;

    // Timer for automatic timeout (1 minute)
    reg [5:0] timeout_counter;
    reg [2:0] cnt; // TODO : make a function to handle PUH+SHdown counter and debounce 
    reg [3:0] s1a ;
    reg [3:0] s2a;
    reg [3:0] s3a;
    reg [3:0] s4a;
    initial begin 
        assign cnt = 0; 
        assign s1a = 4'b0000;
        assign s2a = 4'b0000;
        assign s3a = 4'b0000;
        assign s4a = 4'b0000;
    end
    sevsag s1(.a(s1a), .segsel(5'b01000), .SEG_SEL(SEG_SEL), .SEG_DATA(SEG_DATA));
    sevsag s2(.a(s2a), .segsel(5'b00100), .SEG_SEL(SEG_SEL), .SEG_DATA(SEG_DATA));
    sevsag s3(.a(s3a), .segsel(5'b00010), .SEG_SEL(SEG_SEL), .SEG_DATA(SEG_DATA));
    sevsag s4(.a(s4a), .segsel(5'b00001), .SEG_SEL(SEG_SEL), .SEG_DATA(SEG_DATA));
    
    // Sequential state transition
    always @(posedge clk or posedge reset) begin
        if (reset)
            current_state <= ADMIN_INIT;
        else
            current_state <= next_state;
    end
    
    // Combinational logic for next state and outputs
    always @(*) begin
        // Default values
        next_state = current_state;
        admin_mode_led = 1'b0;
        //seven_segment_display = 7'b1111111; // default to off

        case (current_state)
            ADMIN_INIT: begin
                if(ready)
                    next_state = ADMIN_ENTER;
            end

            ADMIN_ENTER: begin
                if (entered_pass == ADMIN_PASS)
                        next_state = ADMIN_MODE;
            end

            ADMIN_MODE: begin
                admin_mode_led = 1'b1;
                if(ready == 0)
                    next_state = EXIT_ADMIN;
                else begin
                    if (timeout_counter == 20'd60000) // Timeout condition
                        next_state = TIMEOUT;
                    slot_number = loc;
                    if(slot_number >= 11 && slot_number <= 68)begin
                            cnt = 0;
                            next_state = RESTOCKING;
                    end
                end
            end

            RESTOCKING: begin
                admin_mode_led = 1'b1;
                if(ready == 0)
                    next_state = EXIT_ADMIN;
                else begin
                    if(slot_number >= 11 && slot_number <= 19) begin
                        s1a = 1;
                        s2a = slot_number - 10;
                    end
                    else if(slot_number >= 21 && slot_number <= 29)begin
                        s1a = 2;
                        s2a = slot_number - 20;
                    end
                    else if(slot_number >= 31 && slot_number <= 39)begin
                        s1a = 3;
                        s2a = slot_number - 30;
                    end
                    else if(slot_number >= 41 && slot_number <= 49)begin
                        s1a = 4;
                        s2a = slot_number - 40;
                    end
                    else if(slot_number >= 51 && slot_number <= 59)begin
                        s1a = 5;
                        s2a = slot_number - 50;
                    end
                    else if(slot_number >= 61 && slot_number <= 69)begin
                        s1a = 6;
                        s2a = slot_number - 60;
                    end
                    next_state = CONFIRM_RESTOCK;
                end
            end

            CONFIRM_RESTOCK: begin
                admin_mode_led = 1'b1;
                if(ready == 0)
                    next_state = EXIT_ADMIN;
                else begin
                    if(slot_number >= 11 && slot_number <= 19) begin
                        s1a = 1;
                        s2a = slot_number - 10;
                    end
                    else if(slot_number >= 21 && slot_number <= 29)begin
                        s1a = 2;
                        s2a = slot_number - 20;
                    end
                    else if(slot_number >= 31 && slot_number <= 39)begin
                        s1a = 3;
                        s2a = slot_number - 30;
                    end
                    else if(slot_number >= 41 && slot_number <= 49)begin
                        s1a = 4;
                        s2a = slot_number - 40;
                    end
                    else if(slot_number >= 51 && slot_number <= 59)begin
                        s1a = 5;
                        s2a = slot_number - 50;
                    end
                    else if(slot_number >= 61 && slot_number <= 69)begin
                        s1a = 6;
                        s2a = slot_number - 60;
                    end
                    if(cnt >= 0 && cnt <= 9) begin
                        s3a = cnt;
                    end
                    if(confirm_restock) begin
                        //TODO:item_capacity[slot_number] = key;
                        item_capacities[slot_number] = key;
                    end
                    next_state = ADMIN_MODE;
                end
            end

            EXIT_ADMIN: begin
                // Save changes (not implemented)
                next_state = ADMIN_INIT;
            end

            TIMEOUT: begin
                // Save changes due to timeout (not implemented)
                next_state = ADMIN_INIT;
            end

            default: next_state = ADMIN_INIT;
        endcase
    end

    // Timer logic
    always @(posedge clk) begin
        if (current_state == ADMIN_MODE)
            timeout_counter <= (timeout_counter < 20'd60000) ? timeout_counter + 1 : 20'd0;
        else
            timeout_counter <= 20'd0;
    end

endmodule
