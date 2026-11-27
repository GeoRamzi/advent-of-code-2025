import ArgumentParser
import Foundation
import SwiftZ3


struct Day10: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "day10",
        abstract: "Run the Day 10 Advent of Code challenge."
    )
    
    @Argument(help: "Path to the input file for Day 10.")
    var inputFilePath: String

    @Option(name: .shortAndLong, help: "The task to run, 1 or 2.")
    var task: Int

    func run() throws {
        /// Save the start time to measure how long the solution took. 
        let start = DispatchTime.now()

        let fileContents = try String(contentsOfFile: inputFilePath)
        let rawLists = fileContents.split(separator: "\n")
            .map { String($0) }
            .map { $0.split(separator: " ") }
        let indicators = rawLists
                            .map { $0.first! }
                            .map { Array($0) }
                            .map { Array($0[1..<$0.count-1]) }
                            .map { indicatorLightMark(from: $0) }

        let buttons: [[UInt16]] = rawLists.map { parts in
            let buttonParts = parts[1..<(parts.count - 1)]
            return buttonParts.map { substring -> UInt16 in
                var mask: UInt16 = 0
                let inner = substring.dropFirst().dropLast()   // remove ( and )
                let nums = inner.split(separator: ",")
                for n in nums {
                    if let idx = Int(n) {
                        mask |= 1 << idx
                    }
                }
                return mask
            }
        }

        let joltage: [[Int]] = rawLists
                                .map { $0.last! }
                                .map { $0.dropFirst().dropLast() }
                                .map { $0.split(separator: ",") }
                                .map { item in
                                    item.map { Int($0)! }
                                }
        
        let machines = zip(zip(indicators, buttons), joltage)
            .map { val in
                FactoryMachine(indicator: val.0.0, buttons: val.0.1, joltage: val.1)
            }

        // indicators.forEach {
        //     print(String($0, radix: 2))
        // }

        if task == 1 {
            task1(machines)
        } else if task == 2 {
            task2(machines)
        } else {
            print("Invalid task number: '\(task)'. Should be 1 or 2.")
        }

        /// Check the end time to measure how long we took.
        let end = DispatchTime.now()
        let nanos = end.uptimeNanoseconds - start.uptimeNanoseconds
        let seconds = Double(nanos) / 1_000_000_000
        print("Finished in: \(seconds)s")
    }

    func indicatorLightMark(from indicators: [Character]) -> UInt16 {
        var mask: UInt16 = 0
        indicators.enumerated().forEach { index, light in
            if light == "#" {
                mask |= 1 << index  
            }
        }

        return mask
    }

    func task1(_ machines: [FactoryMachine]) {
        let totalPresses = machines.enumerated().map { idx, machine in
            print(idx)
            return machine.solve()
        }.reduce(0, +)

        print("Total button presses required: \(totalPresses)")
    }

    func task2(_ machines: [FactoryMachine]) {
        let totalPresses = machines.enumerated().map { idx, machine in
            print(idx)        
            return machine.solveJoltage()
        }.reduce(0, +)

        print("Total button presses required for joltage: \(totalPresses)")
    }
}
struct FactoryMachine {
    var indicator: UInt16
    var buttons: [UInt16]
    var joltage: [Int]

    init(
        indicator: UInt16,
        buttons: [UInt16],
        joltage: [Int],
    ) {
        self.indicator = indicator
        self.buttons = buttons
        self.joltage = joltage
    }

    func solve() -> Int {
        // BFS to find minimum button presses
        var queue: [(state: UInt16, presses: Int)] = [(0, 0)]
        var visited: Set<UInt16> = [0]

        while !queue.isEmpty {
            let (currentState, presses) = queue.removeFirst()

            // Check if we've reached the target
            if currentState == self.indicator {
                return presses
            }

            // Try pressing each button
            for button in self.buttons {
                let newState = currentState ^ button

                if !visited.contains(newState) {
                    visited.insert(newState)
                    queue.append((newState, presses + 1))
                }
            }
        }

        return -1 // No solution found
    }

    func solveJoltage() -> Int {
        // Convert button masks to counter increments
        let buttonEffects: [[Int]] = buttons.map { buttonMask in
            var effects = Array(repeating: 0, count: joltage.count)
            for i in 0..<joltage.count {
                if (buttonMask & (1 << i)) != 0 {
                    effects[i] = 1
                }
            }
            return effects
        }

        // Use Z3 to solve the integer linear programming problem
        let config = Z3Config()
        let context = Z3Context(configuration: config)
        let optimizer = context.makeOptimize()

        // Create integer variables for button presses (x_i >= 0)
        var buttonVars: [Z3Int] = []
        for i in 0..<buttonEffects.count {
            let v: Z3Int = context.makeConstant(name: "x\(i)", sort: IntSort.self)
            optimizer.assert(v >= context.makeInteger(0))  // Non-negative constraint
            buttonVars.append(v)
        }

        // Add constraints: sum(buttonEffects[i][j] * x_i) == joltage[j] for each counter j
        for j in 0..<joltage.count {
            var terms: [Z3Int] = []
            for i in 0..<buttonEffects.count {
                let coef = buttonEffects[i][j]
                if coef > 0 {
                    let coefExpr = context.makeInteger(Int32(coef))
                    terms.append(coefExpr * buttonVars[i])
                }
            }

            if !terms.isEmpty {
                let sum = terms.reduce(context.makeInteger(0)) { $0 + $1 }
                optimizer.assert(sum == context.makeInteger(Int32(joltage[j])))
            } else {
                // No button affects this counter, must be 0
                if joltage[j] != 0 {
                    return -1  // No solution
                }
            }
        }

        // Minimize sum of all button presses
        let totalPresses = buttonVars.reduce(context.makeInteger(0)) { $0 + $1 }
        _ = optimizer.minimize(totalPresses)

        // Solve
        if optimizer.check() == .satisfiable {
            let model = optimizer.getModel()
            var total = 0
            for v in buttonVars {
                let value = model.int(v)
                total += Int(value)
            }
            return total
        }

        return -1  // No solution found
    }
}

