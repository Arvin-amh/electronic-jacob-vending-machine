module lcd(
    input wire clk,          // System clock
    input wire rst,          // System reset
    output reg [7:0] data,   // Data bus
    output reg rs,           // Register select (0: command, 1: data)
    output reg rw,           // Read/Write (0: write, 1: read)
    output reg en            // Enable signal
);

    // State encoding
    typedef enum logic [2:0] {
        IDLE,
        INIT,
        SETUP,
        WRITE,
        WAIT
    } state_t;

    state_t state, next_state;
    reg [23:0] delay_counter; // 24-bit delay counter
    reg [7:0] char;           // Character to write

    // State transition
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= INIT;
            delay_counter <= 0;
        end else begin
            state <= next_state;
            if (state == WAIT)
                delay_counter <= delay_counter + 1;
            else
                delay_counter <= 0;
        end
    end

    // Next state logic
    always @(*) begin
        next_state = state;
        case (state)
            INIT: if (delay_counter == 1000000) // Initial delay for LCD power up
                      next_state = SETUP;
            SETUP: next_state = WRITE;
            WRITE: next_state = WAIT;
            WAIT: if (delay_counter == 200000) // Wait time after each write
                      next_state = IDLE;
            IDLE: // Do nothing in IDLE state
                next_state = IDLE;
        endcase
    end

    // Output logic
    always @(*) begin
        // Default values
        rs = 0;
        rw = 0;
        en = 0;
        data = 8'b0;
        case (state)
            INIT: begin
                en = 0;
            end
            SETUP: begin
                rs = 0;
                rw = 0;
                en = 1;
                data = 8'b00111000; // Function set: 8-bit, 2 line, 5x8 dots
            end
            WRITE: begin
                rs = 1;
                rw = 0;
                en = 1;
                data = char; // Character to display
            end
            WAIT: begin
                en = 0;
            end
            IDLE: begin
                // Remain idle
            end
        endcase
    end

    // Character to write (example: 'H')
    always @(posedge clk) begin
        if (state == WRITE)
            char <= 8'h48; // ASCII code for 'H'
    end

endmodule


module keypad (
    input wire clk,
    input wire rst,
    output wire [3:0] key // Changed from reg to wire
);

    // Define the keypad matrix
    reg [3:0] row;
    reg [3:0] col;
    reg [3:0] key_pressed;

    // Define the keypad mapping
    reg [3:0] key_map [3:0][3:0];

    // State for row scanning
    reg [1:0] current_row;

    // Initialize the rows, columns, and key_map
    initial begin
        row = 4'b1111;
        col = 4'b1111;
        key_pressed = 4'b0000;
        current_row = 2'b00;

        // Assign values to key_map individually
        key_map[0][0] = 4'h1; key_map[0][1] = 4'h2; key_map[0][2] = 4'h3; key_map[0][3] = 4'hA;
        key_map[1][0] = 4'h4; key_map[1][1] = 4'h5; key_map[1][2] = 4'h6; key_map[1][3] = 4'hB;
        key_map[2][0] = 4'h7; key_map[2][1] = 4'h8; key_map[2][2] = 4'h9; key_map[2][3] = 4'hC;
        key_map[3][0] = 4'hE; key_map[3][1] = 4'h0; key_map[3][2] = 4'hF; key_map[3][3] = 4'hD;
    end

    // Keypad scanning process
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_row <= 2'b00;
            row <= 4'b1111;
            key_pressed <= 4'b0000;
        end else begin
            // Set one row low at a time
            case (current_row)
                2'b00: row <= 4'b1110;
                2'b01: row <= 4'b1101;
                2'b10: row <= 4'b1011;
                2'b11: row <= 4'b0111;
            endcase

            // Check which column is low
            if (col != 4'b1111) begin
                case (col)
                    4'b1110: key_pressed <= key_map[current_row][0];
                    4'b1101: key_pressed <= key_map[current_row][1];
                    4'b1011: key_pressed <= key_map[current_row][2];
                    4'b0111: key_pressed <= key_map[current_row][3];
                endcase
            end else begin
                key_pressed <= 4'b0000; // No key pressed
            end

            // Move to the next row
            current_row <= current_row + 1;
        end
    end

    // Assign the output
    assign key = key_pressed;

endmodule

module User(
    input clk,
    input reset,
    output reg user_mode_led,
    output reg buzzer,         // For indicating errors
    output wire [7:0] lcd_data, // LCD data bus
    output wire lcd_rs,        // LCD register select
    output wire lcd_rw,        // LCD read/write
    output wire lcd_en         // LCD enable
);

    // Instantiate the keypad module
    wire [3:0] key;
    keypad keypad_module (
        .clk(clk),
        .rst(reset),
        .key(key)
    );

    // Instantiate the LCD module
    reg [7:0] lcd_data_in;
    reg [7:0] lcd_position;
    reg lcd_write_strobe;
    lcd lcd_module (
        .clk(clk),
        .rst(reset),
        .data_bus(lcd_data),
        .rs(lcd_rs),
        .rw(lcd_rw),
        .en(lcd_en),
        .data_in(lcd_data_in),
        .write_strobe(lcd_write_strobe),
        .position({6'b000000,lcd_position[1:0]}) // Only pass the lower 2 bits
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
    parameter END_PROCESS       = 3'b000; // Reset to initial state

    // State variables
    reg [2:0] current_state, next_state;

    // User IDs and balances
    localparam USER_1_ID = 2'b00;
    localparam USER_2_ID = 2'b01;
    localparam USER_3_ID = 2'b10;
    localparam USER_1_BAL = 7000;
    localparam USER_2_BAL = 5000;
    localparam USER_3_BAL = 3000;

    // Variables to hold user ID, balance, item number, and item count
    reg [1:0] selected_user;
    reg [13:0] user_balance;
    reg [6:0] selected_item;
    reg [3:0] item_count;
    reg [1:0] user_pass;
    reg [13:0] item_price; // Variable to hold the item price

    // Timer for error indication (3 seconds)
    reg [1:0] error_timer;

    // Item capacities
    reg [3:0] item_capacities [99:0]; // Assuming a maximum of 100 items

    // Initialize item capacities to 0
    integer i;
    initial begin
        for (i = 0; i < 100; i = i + 1) begin
            item_capacities[i] = 4'd0;
        end
    end

    // Sequential state transition
    always @(posedge clk or posedge reset) begin
        if (reset)
            current_state <= USER_SELECT;
        else
            current_state <= next_state;
    end

    // Combinational logic for next state and outputs
    reg first_digit;
    always @(*) begin
        // Default values
        next_state = current_state;
        user_mode_led = 1'b0;
        lcd_data_in = 8'd0;
        lcd_position = 8'd0;
        lcd_write_strobe = 1'b0;
        buzzer = 1'b0;

        case (current_state)
            USER_SELECT: begin
                user_mode_led = 1'b1;
                lcd_position = 8'd0; // First row, first column
                lcd_data_in = "S"; // Display 'S' for Select
                lcd_write_strobe = 1'b1;
                if (key == 4'hA) begin // A key for confirmation
                    selected_user = key[1:0];
                    next_state = USER_VALIDATE;    
                end
            end

            USER_VALIDATE: begin
                user_mode_led = 1'b1;
                lcd_position = 8'd1; // First row, second column
                lcd_data_in = "V"; // Display 'V' for Validate
                lcd_write_strobe = 1'b1;
                user_pass = key[1:0];
                if ((selected_user == USER_1_ID && user_pass == 2'b00) ||
                    (selected_user == USER_2_ID && user_pass == 2'b01) ||
                    (selected_user == USER_3_ID && user_pass == 2'b10)) begin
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
                lcd_position = 8'd16; // Second row, first column
                lcd_data_in = "E"; // Display 'E' for Error
                lcd_write_strobe = 1'b1;
                if (error_timer < 20'd3000) // 3-second error timer
                    error_timer = error_timer + 1;
                else
                    next_state = USER_SELECT;
                    
            end

            USER_BALANCE: begin
                user_mode_led = 1'b1;
                // Display user balance on LCD
                lcd_position = 8'd0; // First row, first column
                lcd_data_in = "B"; // Display 'B' for Balance
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd1; // First row, second column
                lcd_data_in = 8'd48 + (user_balance / 1000) % 10; // Display thousands place
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd2; // First row, third column
                lcd_data_in = 8'd48 + (user_balance / 100) % 10; // Display hundreds place
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd3; // First row, fourth column
                lcd_data_in = 8'd48 + (user_balance / 10) % 10; // Display tens place
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd4; // First row, fifth column
                lcd_data_in = 8'd48 + user_balance % 10; // Display units place
                lcd_write_strobe = 1'b1;

                if (key == 4'hB) begin // B key for item selection 
                    first_digit <= 1'b1;
                    next_state = ITEM_SELECT;
                end
                    
            end

            ITEM_SELECT: begin
                user_mode_led = 1'b1;
                lcd_position = 8'd1; // First row, second column
                lcd_data_in = "I"; // Display 'I' for Item Select
                lcd_write_strobe = 1'b1;

                // If the key is a number key (0-9)
                if (key >= 4'h0 && key <= 4'h9) begin
                    // If this is the first digit of the item number
                    if (first_digit == 1'b1) begin
                        selected_item = key * 10;
                        first_digit = 1'b0;
                    end
                    // If this is the second digit of the item number
                    else begin
                        selected_item = selected_item + key;
                        first_digit = 1'b1;
                    end
                end

                // If the key is the 'B' key (submit button)
                if (key == 4'hB) begin
                    // If the selected item number is within the valid range (1-68)
                    if (selected_item >= 1 && selected_item <= 68)
                        next_state = ITEM_VALIDATE;
                    else begin
                        // Reset the item number and start over
                        selected_item = 0;
                        first_digit = 1'b1;
                    end
                end
                if(key == 4'hE) // E key for exit
                    next_state = END_PROCESS;
            end

            ITEM_VALIDATE: begin
                user_mode_led = 1'b1;
                // Take item count input from the keypad
                item_count = key;

                // Assign the item price based on the selected item
                if (selected_item >= 7'h11 && selected_item <= 7'h17)
                    item_price = 8500;
                else if (selected_item >= 7'h21 && selected_item <= 7'h28)
                    item_price = 6000;
                else if (selected_item >= 7'h31 && selected_item <= 7'h38)
                    item_price = 4500;
                else if (selected_item >= 7'h41 && selected_item <= 7'h48)
                    item_price = 3000;
                else if ((selected_item >= 7'h51 && selected_item <= 7'h58) || (selected_item >= 7'h61 && selected_item <= 7'h68))
                    item_price = 2000;
                else
                    item_price = 0; // Default price (you might want to handle this case differently)

                // Display item price and count on LCD
                lcd_position = 8'd0; // First row, first column
                lcd_data_in = "P"; // Display 'P' for Price
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd1; // First row, second column
                lcd_data_in = 8'd48 + (item_price / 1000) % 10; // Display thousands place
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd2; // First row, third column
                lcd_data_in = 8'd48 + (item_price / 100) % 10; // Display hundreds place
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd3; // First row, fourth column
                lcd_data_in = 8'd48 + (item_price / 10) % 10; // Display tens place
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd4; // First row, fifth column
                lcd_data_in = 8'd48 + item_price % 10; // Display units place
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd5; // First row, sixth column
                lcd_data_in = "C"; // Display 'C' for Count
                lcd_write_strobe = 1'b1;

                lcd_position = 8'd6; // First row, seventh column
                lcd_data_in = 8'd48 + item_count; // Display item count
                lcd_write_strobe = 1'b1;

                // Check item availability and user balance
                if (item_count > 0 && item_count <= item_capacities[selected_item] && user_balance >= (item_price * item_count)) begin
                    next_state = PURCHASE_CONFIRM;
                end else begin
                    next_state = USER_BALANCE;
                end
            end

            PURCHASE_CONFIRM: begin
                user_mode_led = 1'b1;
                lcd_position = 8'd1; // First row, second column
                lcd_data_in = "C"; // Display 'C' for Confirm
                lcd_write_strobe = 1'b1;
                if (key == 4'hD) // D key for confirming purchase
                    next_state = PURCHASE_COMPLETE;
            end

            PURCHASE_COMPLETE: begin
                user_mode_led = 1'b1;
                lcd_position = 8'd16; // Second row, first column
                lcd_data_in = "P"; // Display 'P' for Purchase Complete
                lcd_write_strobe = 1'b1;
                // Update balance and inventory
                user_balance = user_balance - (item_price * item_count);
                item_capacities[selected_item] = item_capacities[selected_item] - item_count;
                next_state = ITEM_SELECT;
            end

            END_PROCESS: begin
                next_state = USER_SELECT;
            end

            default: next_state = USER_SELECT;
        endcase
    end
endmodule

