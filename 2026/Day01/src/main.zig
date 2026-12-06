const std = @import("std");
const Io = std.Io;

fn printMap(map: anytype) void {
    var it = map.iterator();
    std.debug.print("HashMapValues:\n", .{});
    while (it.next()) |entry| {
        std.debug.print("  {any} => {any}\n", .{ entry.key_ptr.*, entry.value_ptr.* });
    }
    return;
}
pub fn main(init: std.process.Init) !void {
    // read file path from args
    const args = try init.minimal.args.toSlice(init.arena.allocator());

    if (args.len < 2) {
        std.debug.print("Error: missing file path\n", .{});
        return;
    }

    // get file handler
    const fpath: []const u8 = args[1];
    const io: Io = init.io;

    // get number of maxes to find
    var num_maxes: u64 = 0;
    if (args.len < 3) {
        num_maxes = 3; // default
    } else {
        num_maxes = try std.fmt.parseInt(u64, args[2], 10);
    }

    const file: Io.File = try std.Io.Dir.cwd().openFile(io, fpath, .{});
    defer file.close(io);

    var buffer: [4096]u8 = undefined;
    var reader = file.reader(io, &buffer);

    // create hash map
    const allocator = std.heap.smp_allocator;

    var frequencies = std.AutoHashMap(i64, i64).init(allocator);
    defer frequencies.deinit();

    // count occurences of each value
    while (try reader.interface.takeDelimiter('\n')) |raw_line| {
        const line = std.mem.trimEnd(u8, raw_line, "\r");
        //std.debug.print("{s}\n", .{line});

        const num = try std.fmt.parseInt(i64, line, 10);
        //std.debug.print("{d}\n\n\n", .{num});

        const entry = try frequencies.getOrPut(num);
        if (entry.found_existing) {
            entry.value_ptr.* += 1;
        } else {
            entry.value_ptr.* = 1;
        }
    }

    // for value n, supply top n values in array
    var top_n_keys = std.AutoHashMap(i64, i64).init(allocator);
    var bottom_n_keys = std.AutoHashMap(i64, i64).init(allocator);

    for (0..num_maxes) |_| {
        var it = frequencies.iterator();
        var curr_top: i64 = 0;
        var curr_top_count: i64 = -1;

        var curr_bottom: i64 = 0;
        var curr_bottom_count: i64 = 230000000; // lazy hard coding

        while (it.next()) |entry| {

            // Check if not already recorded in top n
            const already_recorded = top_n_keys.get(entry.key_ptr.*);
            if (already_recorded == null) {
                // Check if greater than curr_top
                if (entry.value_ptr.* > curr_top_count) {
                    curr_top = entry.key_ptr.*;
                    curr_top_count = entry.value_ptr.*;
                }
            }

            // Check if not already recorded in bottom n
            const already_recorded_bottom = bottom_n_keys.get(entry.key_ptr.*);
            if (already_recorded_bottom == null) {
                // Check if less than curr_bottom_count
                if (entry.value_ptr.* < curr_bottom_count) {
                    curr_bottom = entry.key_ptr.*;
                    curr_bottom_count = entry.value_ptr.*;
                }
            }
        }
        // add i to top n keys
        //std.debug.print("{any}, {any", .{ curr_top, curr_top_count });
        try top_n_keys.put(curr_top, curr_top_count);
        try bottom_n_keys.put(curr_bottom, curr_bottom_count);
    }
    printMap(top_n_keys);

    // get product
    var product: i64 = 1;
    var it = top_n_keys.iterator();
    while (it.next()) |entry| {
        product *= entry.key_ptr.*;
    }
    std.debug.print("The product maxes is {any}\n", .{product});

    product = 1;
    it = bottom_n_keys.iterator();
    while (it.next()) |entry| {
        product *= entry.key_ptr.*;
    }
    std.debug.print("The product is mins is {any}\n", .{product});
}
