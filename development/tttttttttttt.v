`timescale 1ns / 1ps
module button_debounce
  #(
    parameter CLK_FREQUENCY = 40_000_000,
    DEBOUNCE_HZ = 2
    )
  (
   input clk,     // clock
   input reset_n, // asynchronous reset
   input button,  // bouncy button
   output reg debounce // debounced 1-cycle signal
   );

  localparam COUNT_VALUE = CLK_FREQUENCY / DEBOUNCE_HZ;
  reg [1:0] state;
  reg [25:0] count;
  reg button_sync, button_sync_prev;

  always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
      state <= 0;
      debounce <= 0;
      count <= 0;
      button_sync <= 0;
      button_sync_prev <= 0;
    end else begin
      button_sync <= button;
      button_sync_prev <= button_sync;
      debounce <= 0;

      case (state)
        0: begin
          if (button_sync && !button_sync_prev) begin // Detect rising edge
            state <= 1;
            count <= 0;
          end
        end
        1: begin
          if (count < COUNT_VALUE - 1) begin
            count <= count + 1;
          end else begin
            debounce <= 1; // Generate a single pulse
            state <= 0;
          end
        end
      endcase
    end
  end
endmodule

module seven_segment_display(
    input wire clk,
    input wire [15:0] s1a,
    output reg [7:0] set_Data,
    output reg [4:0] see_sel
);
    reg [3:0] digit;
    reg [1:0] digit_select;
    reg [21:0] refresh_counter; // Counter to create a refresh rate

    // Generate a slower clock enable signal for refreshing the display
    always @(posedge clk) begin
        if (refresh_counter[9] == 1)
            refresh_counter <= 0;
        else
            refresh_counter <= refresh_counter + 1;
    end

    // Segment definitions for 0-9
    always @(digit) begin
        case (digit)
            4'd0: set_Data = 8'b00111111;
            4'd1: set_Data = 8'b00000110;
            4'd2: set_Data = 8'b01011011;
            4'd3: set_Data = 8'b01001111;
            4'd4: set_Data = 8'b01100110;
            4'd5: set_Data = 8'b01101101; 
            4'd6: set_Data = 8'b01111101; 
            4'd7: set_Data = 8'b00000111; 
            4'd8: set_Data = 8'b01111111;
            4'd9: set_Data = 8'b01101111;
            default: set_Data = 8'b00000000; // Off
        endcase
    end

    // Multiplexing digits with refresh counter
    always @(posedge clk) begin
        if (refresh_counter[9] == 1) begin
            if(digit_select < 3)
                digit_select <= digit_select + 1;
            else
                digit_select <= 0;

            case (digit_select)
                2'b00: begin
                    digit = s1a[3:0];
                    see_sel = 5'b01000; // Select first 7-segment display
                end
                2'b01: begin
                    digit = s1a[7:4];
                    see_sel = 5'b00100; // Select second 7-segment display
                end
                2'b10: begin
                    digit = s1a[11:8];
                    see_sel = 5'b00010; // Select third 7-segment display
                end
                2'b11: begin
                    digit = s1a[15:12];
                    see_sel = 5'b00001; // Select fourth 7-segment display
                end
            endcase
        end
    end
endmodule

module Admin(
    input clk,
    input reset,
    input ready,
    input confirm_restock,
    input [2:0] entered_pass,
    input [6:0] loc,
    input pushbutton_up,  // Pushbutton for up-counter
    input pushbutton_down, // Pushbutton for down-counter
    output reg admin_mode_led,
    output wire [4:0] SEG_SEL,
    output wire[7:0] SEG_DATA
);

    // State declaration
    parameter ADMIN_INIT = 3'b000;
    parameter ADMIN_ENTER = 3'b001;
    parameter ADMIN_MODE = 3'b010;
    parameter RESTOCKING =  3'b011;
    parameter CONFIRM_RESTOCK = 3'b100;
    parameter EXIT_ADMIN = 3'b101;
    parameter TIMEOUT = 3'b110;

    reg [2:0] current_state, next_state;

    // Admin password
    localparam ADMIN_PASS = 3'b010;

    // Timer for automatic timeout (1 minute)
    reg [5:0] timeout_counter;
    reg [3:0] cnt;
    reg [15:0] s1a;

    reg [6:0] item_capacity [99:0];

    initial begin
        cnt = 0;
        s1a = 16'b0000000011110000;
        // Initialize item capacity array with zeros
        item_capacity[11] = 0;
        item_capacity[12] = 0;  item_capacity[13] = 0;  item_capacity[14] = 0;
        item_capacity[15] = 0;  item_capacity[16] = 0;  item_capacity[17] = 0;
        item_capacity[18] = 0;  item_capacity[19] = 0;  item_capacity[20] = 0;
        item_capacity[21] = 0;  item_capacity[22] = 0;  item_capacity[23] = 0;
        item_capacity[24] = 0;  item_capacity[25] = 0;  item_capacity[26] = 0;
        item_capacity[27] = 0;  item_capacity[28] = 0;  item_capacity[29] = 0;
        item_capacity[30] = 0;  item_capacity[31] = 0;  item_capacity[32] = 0;
        item_capacity[33] = 0;  item_capacity[34] = 0;  item_capacity[35] = 0;
        item_capacity[36] = 0;  item_capacity[37] = 0;  item_capacity[38] = 0;
        item_capacity[39] = 0;  item_capacity[40] = 0;  item_capacity[41] = 0;
        item_capacity[42] = 0;  item_capacity[43] = 0;  item_capacity[44] = 0;
        item_capacity[45] = 0;  item_capacity[46] = 0;  item_capacity[47] = 0;
        item_capacity[48] = 0;  item_capacity[49] = 0;  item_capacity[50] = 0;
        item_capacity[51] = 0;  item_capacity[52] = 0;  item_capacity[53] = 0;
        item_capacity[54] = 0;  item_capacity[55] = 0;  item_capacity[56] = 0;
        item_capacity[57] = 0;  item_capacity[58] = 0;  item_capacity[59] = 0;
        item_capacity[60] = 0;  item_capacity[61] = 0;  item_capacity[62] = 0;
        item_capacity[63] = 0;  item_capacity[64] = 0;  item_capacity[65] = 0;
        item_capacity[66] = 0;  item_capacity[67] = 0;  item_capacity[68] = 0;
        item_capacity[69] = 0;  item_capacity[70] = 0;  item_capacity[71] = 0;
        item_capacity[72] = 0;  item_capacity[73] = 0;  item_capacity[74] = 0;
        item_capacity[75] = 0;  item_capacity[76] = 0;  item_capacity[77] = 0;
        item_capacity[78] = 0;  item_capacity[79] = 0;  item_capacity[80] = 0;
        item_capacity[81] = 0;  item_capacity[82] = 0;  item_capacity[83] = 0;
        item_capacity[84] = 0;  item_capacity[85] = 0;  item_capacity[86] = 0;
        item_capacity[87] = 0;  item_capacity[88] = 0;  item_capacity[89] = 0;
        item_capacity[90] = 0;  item_capacity[91] = 0;  item_capacity[92] = 0;
        item_capacity[93] = 0;  item_capacity[94] = 0;  item_capacity[95] = 0;
        item_capacity[96] = 0;  item_capacity[97] = 0;  item_capacity[98] = 0;
        item_capacity[99] = 0;
    end

    seven_segment_display ss(.clk(clk), .s1a(s1a), .set_Data(SEG_DATA), .see_sel(SEG_SEL));
    wire debounced_up, debounced_down;

    // Instantiate debounce modules for up and down buttons
    button_debounce #(
        .CLK_FREQUENCY(40_000_000),
        .DEBOUNCE_HZ(2)
    ) debounce_up_inst (
        .clk(clk),
        .reset_n(1'b1),
        .button(pushbutton_up),
        .debounce(debounced_up)
    );

    button_debounce #(
        .CLK_FREQUENCY(40_000_000),
        .DEBOUNCE_HZ(2)
    ) debounce_down_inst (
        .clk(clk),
        .reset_n(1'b1),
        .button(pushbutton_down),
        .debounce(debounced_down)
    );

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

        case (current_state)
            ADMIN_INIT: begin
                if (ready)
                    next_state = ADMIN_ENTER;
            end

            ADMIN_ENTER: begin
                if (entered_pass == ADMIN_PASS)
                    next_state = ADMIN_MODE;
            end

            ADMIN_MODE: begin
                admin_mode_led = 1'b1;
                if (ready == 0)
                    next_state = EXIT_ADMIN;
                else begin
                    if (timeout_counter == 20'd60000) // Timeout condition
                        next_state = TIMEOUT;
                    if (loc >= 11 && loc <= 68) begin
                        cnt = 4'b0000;
                        next_state = RESTOCKING;
                    end
                end
            end

            RESTOCKING: begin
                admin_mode_led = 1'b1;
                if (ready == 0)
                    next_state = EXIT_ADMIN;
                else begin
                    if (debounced_up) begin
                        if (cnt < 9)
                            cnt <= cnt + 1;
                        else
                            cnt <= 0; // Wrap around to 0 if cnt goes above 9
                    end
                    if (debounced_down) begin
                        if (cnt > 0)
                            cnt <= cnt - 1;
                        else
                            cnt <= 9; // Wrap around to 9 if cnt goes below 0
                    end
                end
            end

            CONFIRM_RESTOCK: begin
                admin_mode_led = 1'b1;
                if (ready == 0)
                    next_state = EXIT_ADMIN;
                else begin
                    if (confirm_restock) begin
                        item_capacity[loc] = cnt;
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

    // Update display values
    always @(*) begin
        if (loc >= 11 && loc <= 19) begin
            s1a[3:0] = 4'b0001;
            s1a[7:4] = loc - 10;
        end
        else if (loc >= 21 && loc <= 29) begin
            s1a[3:0] = 4'b0010;
            s1a[7:4]= loc - 20;
        end
        else if (loc >= 31 && loc <= 39) begin
            s1a[3:0] = 4'b0011;
            s1a[7:4]= loc - 30;
        end
        else if (loc >= 41 && loc <= 49) begin
            s1a[3:0] = 4'b0100;
            s1a[7:4]= loc - 40;
        end
        else if (loc >= 51 && loc <= 59) begin
            s1a[3:0] = 4'b0101;
            s1a[7:4]= loc - 50;
        end
        else if (loc >= 61 && loc <= 68) begin
            s1a[3:0] = 4'b0110;
            s1a[7:4]= loc - 60;
        end
        if (cnt >= 0 && cnt <= 9) begin
            s1a[11:8] = cnt;
        end
    end

    // Timer logic
    always @(posedge clk) begin
        if (current_state == ADMIN_MODE)
            timeout_counter <= (timeout_counter < 20'd60000) ? timeout_counter + 1 : 20'd0;
        else
            timeout_counter <= 20'd0;
    end
endmodule
