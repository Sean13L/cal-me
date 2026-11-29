import Foundation

/// RFC 4180 CSV: quoted fields, doubled quotes, embedded newlines, optional BOM.
public enum CSV {
    public static func parse(_ text: String) -> [[String: String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var chars = Array(text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text)
        chars.append("\n")
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if inQuotes {
                if c == "\"" {
                    if i + 1 < chars.count, chars[i + 1] == "\"" { field.append("\""); i += 1 } else { inQuotes = false }
                } else { field.append(c) }
            } else if c == "\"" {
                inQuotes = true
            } else if c == "," {
                row.append(field); field = ""
            } else if c == "\n" || c == "\r\n" || c == "\r" {
                row.append(field); field = ""
                if !(row.count == 1 && row[0].isEmpty) { rows.append(row) }
                row = []
            } else {
                field.append(c)
            }
            i += 1
        }
        guard let header = rows.first else { return [] }
        return rows.dropFirst().map { values in
            Dictionary(zip(header, values + Array(repeating: "", count: max(0, header.count - values.count))),
                       uniquingKeysWith: { a, _ in a })
        }
    }
}
