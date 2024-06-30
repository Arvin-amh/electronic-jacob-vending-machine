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
