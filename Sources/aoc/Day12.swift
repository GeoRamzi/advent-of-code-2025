import ArgumentParser
import Foundation


struct Day12: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "day12",
        abstract: "Run the Day 12 Advent of Code challenge."
    )

    @Argument(help: "Path to the input file for Day 12.")
    var inputFilePath: String

    @Option(name: .shortAndLong, help: "The task to run, 1 or 2.")
    var task: Int

    func run() throws {
        /// Save the start time to measure how long the solution took. 
        let start = DispatchTime.now()

        let fileContents = try String(contentsOfFile: inputFilePath)
        let grids = fileContents.split(separator: "\n\n").last!
            .split(separator: "\n")
            .map { row in
                let xy = row.split(separator: " ").first!
                let x = Int(String(xy.split(separator: "x").first!))!
                let _y = String(xy.split(separator: "x").last!)
                let endIndex = _y.index(_y.startIndex, offsetBy: _y.count - 1)
                let y = Int(String(_y[_y.startIndex..<endIndex]))!



                let indices = row.split(separator: " ")
                    .dropFirst()
                    .map { Int(String($0))! }

                return PresentGrid(x: x, y: y, presentCounts: indices)
            }
        let shapes = fileContents.split(separator: "\n\n").dropLast()
            .map { shape in
                return shape.split(separator: "\n")
                    .dropFirst()
                    .map { row in
                        Array(row).map{String($0)}
                    }
            }

        if task == 1 {
            task1(shapes: shapes, grids: grids)
        } else if task == 2 {

        } else {
            print("Invalid task number: '\(task)'. Should be 1 or 2.")
        }
    }

    func task1(shapes: [[[String]]], grids: [PresentGrid]) {
        let shapeSizes = shapes.map { shape in
            shape.flatMap {$0}.count(where: {$0 == "#"})
        }

        var successfulRegionCount = 0

        grids.forEach { grid in
            ///Iterate over every grid, check if the shapes requested would fit
            let gridSize = grid.x * grid.y
            var gridCount = 0

            grid.presentCounts.enumerated().forEach { index, value in
                if value != 0 {
                    (0..<value).forEach { _ in
                        gridCount += shapeSizes[index]
                    }
                }
            }
            print(gridCount)
            if gridCount <= gridSize {
                successfulRegionCount += 1
            }
        }

        print(successfulRegionCount)
    }
}

struct PresentGrid { 
    let x: Int
    let y: Int
    let presentCounts: [Int]
}