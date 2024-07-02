module Admin(
    input clk,
    input reset,
    input [1:0] dipswitch,   // Input for selecting slot and confirming restock
    input [3:0] pushbuttons, // Two buttons for increment/decrement, one for confirming, one for mode toggle
    output reg admin_mode_led,
    output reg [6:0] seven_segment_display // 7-segment display for slot/item count
);

    // State declaration
    typedef enum reg [2:0] {
        ADMIN_INIT,
        ADMIN_ENTER,
        ADMIN_MODE,
        RESTOCKING,
        CONFIRM_RESTOCK,
        EXIT_ADMIN,
        TIMEOUT
    } state_t;

    state_t current_state, next_state;

    // Admin password
    localparam ADMIN_PASS = 2'b10;

    // Variables to hold slot number and item count
    reg [3:0] slot_number;
    reg [3:0] item_count;
    reg [1:0] entered_pass;

    // Timer for automatic timeout (1 minute)
    reg [5:0] timeout_counter;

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
        seven_segment_display = 7'b1111111; // default to off

        case (current_state)
            ADMIN_INIT: begin
                next_state = ADMIN_ENTER;
            end

            ADMIN_ENTER: begin
                if (dipswitch == ADMIN_PASS) begin
                    next_state = ADMIN_MODE;
                end else begin
                    // remain in ADMIN_ENTER until correct password
                end
            end

            ADMIN_MODE: begin
                admin_mode_led = 1'b1;
                if (pushbuttons[3]) // Toggle admin mode
                    next_state = EXIT_ADMIN;
                else if (timeout_counter == 60) // Timeout condition
                    next_state = TIMEOUT;
                else if (dipswitch != 2'b00) // Slot selected
                    next_state = RESTOCKING;
            end

            RESTOCKING: begin
                admin_mode_led = 1'b1;
                slot_number = dipswitch;
                if (pushbuttons[0]) // Increment item count
                    item_count = item_count + 1;
                else if (pushbuttons[1]) // Decrement item count
                    item_count = item_count - 1;
                else if (pushbuttons[2]) // Confirm restock
                    next_state = CONFIRM_RESTOCK;
            end

            CONFIRM_RESTOCK: begin
                admin_mode_led = 1'b1;
                // Save item count to memory (not implemented)
                next_state = ADMIN_MODE;
            end

            EXIT_ADMIN: begin
                // Save changes (not implemented)
                next_state = ADMIN_INIT;
            end

            TIMEOUT: begin
                // Save changes due to timeout (not implemented)
                next_state = ADMIN_INIT;
            end
=
            default: next_state = ADMIN_INIT;
        endcase
    end

    // Timer logic
    always @(posedge clk) begin
        if (current_state == ADMIN_MODE && !pushbuttons[3])
            timeout_counter <= timeout_counter + 1;
        else
            timeout_counter <= 0;
    end

    // Display logic for seven segment display
    always @(*) begin
        if (current_state == RESTOCKING || current_state == CONFIRM_RESTOCK) begin
            seven_segment_display = {slot_number, item_count};
        end else begin
            seven_segment_display = 7'b1111111; // Display off
        end
    end

endmodule
