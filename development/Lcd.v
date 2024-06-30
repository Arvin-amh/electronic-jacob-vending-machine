module lcd (
    input wire clk,
    input wire rst,
    output reg [7:0] data_bus,  // 8-bit data bus
    output reg rs,             // Register select (0: instruction, 1: data)
    output reg rw,             // Read/Write (0: write, 1: read)
    output reg en,             // Enable signal
    input wire [7:0] data_in,  // Data input for the LCD
    input wire write_strobe,   // Strobe signal to write data
    input wire [1:0] position  // Position on the LCD (row and column)
);

    // States for the FSM
    reg [3:0] state;
    reg [19:0] delay_counter; // Counter for delays

    // State encoding
    localparam IDLE        = 4'b0000,
               INIT        = 4'b0001,
               FUNCTION_SET= 4'b0010,
               DISPLAY_CTRL= 4'b0011,
               DISPLAY_CLR = 4'b0100,
               ENTRY_MODE  = 4'b0101,
               WRITE       = 4'b0110,
               WAIT        = 4'b0111;

    // Initialization sequence commands
    localparam FUNCTION_SET_CMD   = 8'b00111000,
               DISPLAY_CTRL_CMD   = 8'b00001100,
               DISPLAY_CLR_CMD    = 8'b00000001,
               ENTRY_MODE_CMD     = 8'b00000110;

    initial begin
        state = INIT;
        delay_counter = 20'd0;
        data_bus = 8'd0;
        rs = 1'b0;
        rw = 1'b0;
        en = 1'b0;
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= INIT;
            delay_counter <= 20'd0;
            data_bus <= 8'd0;
            rs <= 1'b0;
            rw <= 1'b0;
            en <= 1'b0;
        end else begin
            case (state)
                INIT: begin
                    if (delay_counter < 20'd30000) // 15ms delay
                        delay_counter <= delay_counter + 1;
                    else begin
                        state <= FUNCTION_SET;
                        delay_counter <= 20'd0;
                    end
                end
                FUNCTION_SET: begin
                    data_bus <= FUNCTION_SET_CMD;
                    rs <= 1'b0;
                    rw <= 1'b0;
                    en <= 1'b1;
                    state <= WAIT;
                end
                DISPLAY_CTRL: begin
                    data_bus <= DISPLAY_CTRL_CMD;
                    rs <= 1'b0;
                    rw <= 1'b0;
                    en <= 1'b1;
                    state <= WAIT;
                end
                DISPLAY_CLR: begin
                    data_bus <= DISPLAY_CLR_CMD;
                    rs <= 1'b0;
                    rw <= 1'b0;
                    en <= 1'b1;
                    state <= WAIT;
                end
                ENTRY_MODE: begin
                    data_bus <= ENTRY_MODE_CMD;
                    rs <= 1'b0;
                    rw <= 1'b0;
                    en <= 1'b1;
                    state <= WAIT;
                end
                WRITE: begin
                    if (write_strobe) begin
                        data_bus <= data_in;
                        rs <= 1'b1;
                        rw <= 1'b0;
                        en <= 1'b1;
                        state <= WAIT;
                    end else begin
                        en <= 1'b0;
                        state <= IDLE;
                    end
                end
                WAIT: begin
                    if (delay_counter < 20'd2000) // Small delay for command processing
                        delay_counter <= delay_counter + 1;
                    else begin
                        en <= 1'b0;
                        delay_counter <= 20'd0;
                        state <= (state == WRITE) ? IDLE : (state + 1);
                    end
                end
                IDLE: begin
                    if (write_strobe) state <= WRITE;
                end
                default: state <= INIT;
            endcase
        end
    end
endmodule
