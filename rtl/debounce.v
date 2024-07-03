module button_debounce (
    input wire clk,         // 40 MHz clock
    input wire rst,         // Asynchronous reset
    input wire button_in,   // Raw button input
    output reg button_out   // Debounced button output
);

// Parameters for the debounce time calculation
parameter integer DEBOUNCE_TIME_MS = 20;
parameter integer CLOCK_FREQ_MHZ = 40;
parameter integer CLOCK_CYCLES = DEBOUNCE_TIME_MS * 1000 * CLOCK_FREQ_MHZ;

reg [19:0] counter;       // 20-bit counter to handle 20 ms delay at 40 MHz
reg button_sync_0;        // First stage of synchronizing button input
reg button_sync_1;        // Second stage of synchronizing button input

// Synchronize the button input to the clock domain
always @(posedge clk or posedge rst) begin
    if (rst) begin
        button_sync_0 <= 1'b0;
        button_sync_1 <= 1'b0;
    end else begin
        button_sync_0 <= button_in;
        button_sync_1 <= button_sync_0;
    end
end

// Debounce logic
always @(posedge clk or posedge rst) begin
    if (rst) begin
        counter <= 0;
        button_out <= 1'b0;
    end else begin
        if (button_sync_1 == 1'b1) begin
            if (counter < CLOCK_CYCLES) begin
                counter <= counter + 1;
            end else begin
                button_out <= 1'b1;
            end
        end else begin
            counter <= 0;
            button_out <= 1'b0;
        end
    end
end

endmodule
