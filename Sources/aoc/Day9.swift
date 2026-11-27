import ArgumentParser
import Foundation
import GEOSwift

typealias Vector2 = SIMD2<Int>

struct Day9: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "day9",
        abstract: "Run the Day 9 Advent of Code challenge."
    )
    
    @Argument(help: "Path to the input file for Day 9.")
    var inputFilePath: String

    @Option(name: .shortAndLong, help: "The task to run, 1 or 2.")
    var task: Int

    func run() throws {
        /// Save the start time to measure how long the solution took. 
        let start = DispatchTime.now()

        let fileContents = try String(contentsOfFile: inputFilePath)
        let tileLocations = fileContents.split(separator: "\n")
            .map { String($0) }
            .map { $0.split(separator: ",") }
            .map { Vector2(x: Int($0[0])!, y: Int($0[1])!) }

        if task == 1 {
            task1(tileLocations)
        } else if task == 2 {
            task2(tileLocations)
        } else {
            print("Invalid task number: '\(task)'. Should be 1 or 2.")
        }

        /// Check the end time to measure how long we took.
        let end = DispatchTime.now()
        let nanos = end.uptimeNanoseconds - start.uptimeNanoseconds
        let seconds = Double(nanos) / 1_000_000_000
        print("Finished in: \(seconds)s")
    }

    func task1(_ tileLocations: [Vector2]) {
        var largest = 0
        tileLocations.enumerated().forEach { idx, originLocation in
            print(idx)
            tileLocations.forEach { destinationLocation in
                let dif = originLocation.distance(to: destinationLocation)
                let size = abs(dif.x+1) * abs(dif.y+1)
                if size > largest {
                    largest = size
                }
                // print("\(originLocation), \(destinationLocation), dif: \(dif), size: \(size)")
            }
        }

        print("Largest size: \(largest)")
    }

    func task2(_ tileLocations: [Vector2]) {
        // Create a polygon from the red tile locations
        // The tiles form a closed loop in the order given
        let coordinates = tileLocations.map { Point(x: Double($0.x), y: Double($0.y)) }

        // Create a polygon - need to close it by adding the first point at the end
        guard let polygon = try? Polygon(exterior: Polygon.LinearRing(points: coordinates + [coordinates[0]])) else {
            print("Failed to create polygon")
            return
        }

        var largest = 0

        // Try all pairs of red tiles as opposite corners
        for (i, corner1) in tileLocations.enumerated() {
            for corner2 in tileLocations[(i+1)...] {
                // Create rectangle with these opposite corners
                let minX = min(corner1.x, corner2.x)
                let maxX = max(corner1.x, corner2.x)
                let minY = min(corner1.y, corner2.y)
                let maxY = max(corner1.y, corner2.y)

                // Create the rectangle as a polygon (small inset to check interior containment)
                let offset = 0.001  // Small offset to ensure we're strictly inside
                let rectPoints = [
                    Point(x: Double(minX) + offset, y: Double(minY) + offset),
                    Point(x: Double(maxX) - offset, y: Double(minY) + offset),
                    Point(x: Double(maxX) - offset, y: Double(maxY) - offset),
                    Point(x: Double(minX) + offset, y: Double(maxY) - offset),
                    Point(x: Double(minX) + offset, y: Double(minY) + offset)
                ]

                guard let rectangle = try? Polygon(exterior: Polygon.LinearRing(points: rectPoints)) else {
                    continue
                }

                // Check if the rectangle is covered by the polygon
                if (try? polygon.covers(rectangle)) == true {
                    let area = (maxX - minX + 1) * (maxY - minY + 1)
                    if area > largest {
                        largest = area
                    }
                }
            }
        }

        print("Largest size: \(largest)")
    }
}

extension Vector2 {
    func distance(to other: Vector2) -> Vector2 {
        other &- self
    }
}