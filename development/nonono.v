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

module seven_segment_driver (
    input [3:0] count,
    output reg [7:0] seg,
    output [4:0] seg_sel
);
    always @(*) begin
        case (count)
            4'd0: seg = 8'b00111111;
            4'd1: seg = 8'b00000110;
            4'd2: seg = 8'b01011011;
            4'd3: seg = 8'b01001111;
            4'd4: seg = 8'b01100110;
            4'd5: seg = 8'b01101101;
            4'd6: seg = 8'b01111101;
            4'd7: seg = 8'b00000111;
            4'd8: seg = 8'b01111111;
            4'd9: seg = 8'b01101111;
            default: seg = 8'b00000000; // Off
        endcase
    end
    assign seg_sel = 5'b00001;
endmodule
module main (
    input clk,
    input reset_n,
    input button_inc,
    input button_dec,
    output [7:0] seg,
    output [4:0] seg_sel
);
    wire debounced_button_inc;
    wire debounced_button_dec;
    reg [3:0] count;
    reg prev_debounce_inc;
    reg prev_debounce_dec;

    // Instantiate the increment debounce module
    button_debounce #(
        .CLK_FREQUENCY(40_000_000),
        .DEBOUNCE_HZ(2)
    ) debounce_inc_inst (
        .clk(clk),
        .reset_n(reset_n),
        .button(button_inc),
        .debounce(debounced_button_inc)
    );

    // Instantiate the decrement debounce module
    button_debounce_decrement #(
        .CLK_FREQUENCY(40_000_000),
        .DEBOUNCE_HZ(2)
    ) debounce_dec_inst (
        .clk(clk),
        .reset_n(reset_n),  
        .button(button_dec),
        .debounce(debounced_button_dec)
    );

    // Instantiate the seven-segment display driver
    seven_segment_driver seg_driver (
        .count(count),
        .seg(seg),
        .seg_sel(seg_sel)
    );

    // Counter logic
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            count <= 0;
            prev_debounce_inc <= 0;
            prev_debounce_dec <= 0;
        end else begin
            if (debounced_button_inc && !prev_debounce_inc) begin
                if (count < 9) begin
                    count <= count + 1;
                end else begin
                    count <= 0; // Reset to 0 after 9
                end
            end
            if (debounced_button_dec && !prev_debounce_dec) begin
                if (count > 0) begin
                    count <= count - 1;
                end else begin
                    count <= 0; // Reset to 9 if it goes below 0
                end
            end
            prev_debounce_inc <= debounced_button_inc;
            prev_debounce_dec <= debounced_button_dec;
        end
    end
endmodule