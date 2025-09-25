# Minesweeper Game (x86 Assembly)

A simple command-line implementation of the classic Minesweeper game written in x86 Assembly language using NASM syntax. This game runs as a .COM executable in a DOS environment (MS-DOS or DOSBox).

## Description

This Minesweeper game features a text-based grid where players must reveal cells without hitting hidden bombs. It includes multiple difficulty levels, a health system (lives), sound effects, and a menu-driven interface. The grid is displayed with borders for clarity, and the game tracks revealed safe cells and bomb positions.

## Features

- **Difficulty Levels**: Easy (2x2 grid, 1 bomb, 1 life), Medium (4x4 grid, 5 bombs, 5 lives), Hard (8x8 grid, 10 bombs, 5 lives)
- **Health System**: Lose a life when hitting a bomb; game over when lives reach zero
- **Random Bomb Placement**: Bombs are placed randomly each game
- **Sound Effects**: Audio feedback for winning and losing
- **End-Game Summary**: Reveals all cells, lists chosen safe numbers, and bomb positions
- **Quit Option**: Press 'q' to return to menu at any time
- **Text-Based UI**: Simple, bordered grid display in the console

## Requirements

- **Assembler**: NASM (Netwide Assembler)
- **Environment**: DOS-compatible system (e.g., DOSBox, MS-DOS, or a DOS emulator)
- **Hardware**: Basic PC with sound support (PC speaker) for audio effects

## Installation and Build

1. Ensure NASM is installed on your system.
2. Assemble the source file into a .COM executable:

   ```
   nasm -f bin minesweeper_fixed.asm -o minesweeper.com
   ```

   This creates a `minesweeper.com` file that can be run in DOS.

## How to Run

1. In a DOS environment (e.g., DOSBox), navigate to the directory containing `minesweeper.com`.
2. Execute the program:

   ```
   minesweeper.com
   ```

3. Follow the on-screen menu to select a difficulty level and start playing.

## Gameplay Instructions

- **Objective**: Reveal all safe cells on the grid without hitting bombs. Win by uncovering all non-bomb cells.
- **Grid Display**: The grid is shown as a table with borders. Unrevealed cells display their number (1 to grid_size^2). Revealed safe cells are blank. Bombs are marked with '*' when revealed or at game end.
- **Lives**: You start with a set number of lives based on difficulty. Hitting a bomb reduces your lives by 1.
- **Game Over**: Lose when lives reach 0. Win when all safe cells are revealed.
- **End Screen**: Displays the full grid, list of chosen safe cell numbers, and bomb positions.

## Controls

- **Menu Selection**: Enter '1' for Easy, '2' for Medium, '3' for Hard, '4' to Quit.
- **Cell Selection**: Enter the number of the cell you want to reveal (1 to grid_size^2).
- **Quit During Game**: Enter 'q' or 'Q' to return to the main menu.
- **Input Confirmation**: Press Enter after typing your choice.

## Difficulty Levels

| Level  | Grid Size | Bombs | Lives |
|--------|-----------|-------|-------|
| Easy   | 2x2       | 1     | 1     |
| Medium | 4x4       | 5     | 5     |
| Hard   | 8x8       | 10    | 5     |

## Notes

- The game uses a fixed random seed (42) for consistent bomb placement across runs, making it deterministic for testing.
- Sound effects are played via the PC speaker.
- This is a learning project demonstrating low-level programming in Assembly.

## License

This project is released into the public domain. Feel free to modify and distribute as needed.
