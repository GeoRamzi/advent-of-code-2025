import ArgumentParser
import Foundation


struct Day11: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "day11",
        abstract: "Run the Day 11 Advent of Code challenge."
    )
    
    @Argument(help: "Path to the input file for Day 11.")
    var inputFilePath: String

    @Option(name: .shortAndLong, help: "The task to run, 1 or 2.")
    var task: Int

    func run() throws {
        /// Save the start time to measure how long the solution took. 
        let start = DispatchTime.now()

        let fileContents = try String(contentsOfFile: inputFilePath)
        let rawServers = fileContents.split(separator: "\n")
            .map { String($0) }

        // Build a graph using a dictionary: node_id -> [connected_node_ids]
        var graph: [String: [String]] = [:]

        for line in rawServers {
            let parts = line.split(separator: ":")
            let id = String(parts[0])

            if parts.count > 1 {
                let connections = parts[1].split(separator: " ").map { String($0) }
                graph[id] = connections
            } else {
                graph[id] = []
            }
        }

        if task == 1 {
            // Check if "you" exists in the graph
            guard graph["you"] != nil else {
                print("Could not find 'you' in the graph!")
                return
            }

            // Count all paths from "you" to "out"
            var memo: [String: Int] = [:]
            let pathCount = countPaths(from: "you", graph: graph, memo: &memo)
            print("Number of paths from 'you' to 'out': \(pathCount)")
        } else if task == 2 {
            // Check if required nodes exist in the graph
            guard graph["svr"] != nil else {
                print("Could not find 'svr' in the graph!")
                return
            }
            guard graph["dac"] != nil else {
                print("Could not find 'dac' in the graph!")
                return
            }
            guard graph["fft"] != nil else {
                print("Could not find 'fft' in the graph!")
                return
            }

            // Count paths from "svr" to "out" that visit both dac and fft
            // We need to count: svr -> ... -> dac -> ... -> fft -> ... -> out
            //              AND: svr -> ... -> fft -> ... -> dac -> ... -> out

            var memoAvoiding: [String: [String: Int]] = [:]

            // Path 1: svr -> dac -> fft -> out
            let svrToDac = countPathsAvoiding(from: "svr", to: "dac", graph: graph, avoid: ["fft"], memo: &memoAvoiding)
            let dacToFft = countPathsAvoiding(from: "dac", to: "fft", graph: graph, avoid: ["dac"], memo: &memoAvoiding)
            let fftToOut1 = countPathsAvoiding(from: "fft", to: "out", graph: graph, avoid: ["dac", "fft"], memo: &memoAvoiding)
            let path1Count = svrToDac * dacToFft * fftToOut1

            // Path 2: svr -> fft -> dac -> out
            let svrToFft = countPathsAvoiding(from: "svr", to: "fft", graph: graph, avoid: ["dac"], memo: &memoAvoiding)
            let fftToDac = countPathsAvoiding(from: "fft", to: "dac", graph: graph, avoid: ["fft"], memo: &memoAvoiding)
            let dacToOut = countPathsAvoiding(from: "dac", to: "out", graph: graph, avoid: ["dac", "fft"], memo: &memoAvoiding)
            let path2Count = svrToFft * fftToDac * dacToOut

            let totalPaths = path1Count + path2Count
            print("Paths that visit both 'dac' and 'fft': \(totalPaths)")
        } else {
            print("Invalid task number: '\(task)'. Should be 1 or 2.")
        }

        /// Check the end time to measure how long we took.
        let end = DispatchTime.now()
        let nanos = end.uptimeNanoseconds - start.uptimeNanoseconds
        let seconds = Double(nanos) / 1_000_000_000
        print("Finished in: \(seconds)s")
    }

    /// Recursively count all paths from a given node to "out"
    /// Uses memoization to avoid recalculating paths for nodes we've already visited
    func countPaths(from nodeId: String, graph: [String: [String]], memo: inout [String: Int]) -> Int {
        // Check if we've already calculated paths from this node
        if let cached = memo[nodeId] {
            return cached
        }

        // Base case: if this is "out", we've found a complete path
        if nodeId == "out" {
            memo[nodeId] = 1
            return 1
        }

        // Get the connections for this node
        guard let connections = graph[nodeId] else {
            memo[nodeId] = 0
            return 0
        }

        // If there are no connections, there are 0 paths to "out"
        if connections.isEmpty {
            memo[nodeId] = 0
            return 0
        }

        // Recursive case: sum up all paths from connected nodes
        var totalPaths = 0
        for connectedNodeId in connections {
            totalPaths += countPaths(from: connectedNodeId, graph: graph, memo: &memo)
        }

        // Cache the result before returning
        memo[nodeId] = totalPaths
        return totalPaths
    }

    /// Count paths from one node to another, while avoiding certain nodes
    /// This is like countPaths but stops when reaching the target and avoids certain nodes
    /// The avoid list applies to intermediate nodes, not the start or target
    func countPathsAvoiding(from nodeId: String, to target: String, graph: [String: [String]], avoid: [String], memo: inout [String: [String: Int]], isStart: Bool = true) -> Int {
        // Create a memo key that includes the avoid list
        let avoidKey = avoid.sorted().joined(separator: ",")

        // Check memo (but not for the start node on first call)
        if !isStart, let cached = memo[avoidKey]?[nodeId] {
            return cached
        }

        // Base case: reached the target
        if nodeId == target {
            if memo[avoidKey] == nil {
                memo[avoidKey] = [:]
            }
            memo[avoidKey]![nodeId] = 1
            return 1
        }

        // Don't traverse through nodes we're avoiding (but allow the start node)
        if !isStart && avoid.contains(nodeId) {
            if memo[avoidKey] == nil {
                memo[avoidKey] = [:]
            }
            memo[avoidKey]![nodeId] = 0
            return 0
        }

        // Get connections
        guard let connections = graph[nodeId] else {
            if memo[avoidKey] == nil {
                memo[avoidKey] = [:]
            }
            memo[avoidKey]![nodeId] = 0
            return 0
        }

        // Count paths through all connections (no longer at start)
        var totalPaths = 0
        for connectedNodeId in connections {
            totalPaths += countPathsAvoiding(from: connectedNodeId, to: target, graph: graph, avoid: avoid, memo: &memo, isStart: false)
        }

        if memo[avoidKey] == nil {
            memo[avoidKey] = [:]
        }
        memo[avoidKey]![nodeId] = totalPaths
        return totalPaths
    }
}

struct ServerRack {
    let id: String
    var connectedServers: [ServerRack]
    var isStartServer: Bool
    var isTargetServer: Bool

    func strfmt() -> String {
        var returnString = "\(id):"

        connectedServers.forEach {
            returnString += " \($0.id)"
        }

        if self.isTargetServer { returnString += " out" }

        return returnString
    }
}