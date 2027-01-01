use std::error::Error;
use std::io::{self, BufRead};
use tree_sitter::{InputEdit, Node, Parser, Point};

fn point(bytes: &[u8]) -> Point {
    let mut row = 0;
    let mut column = 0;
    for b in bytes {
        if *b == b'\n' { row += 1; column = 0; } else { column += 1; }
    }
    Point::new(row,column)
}

fn replace(document: &mut String, start: usize, end: usize, insertion: &str) -> Result<InputEdit,String> {
    if start > end || !document.is_char_boundary(start) || !document.is_char_boundary(end) {
        return Err("edit is outside the input or splits a UTF-8 scalar".into());
    }
    if document.len()- (end-start) + insertion.len() > 65536 {
        return Err("editor limit exceeds 65536 bytes".into());
    }
    let start_position = point(&document.as_bytes()[..start]);
    let old_end_position = point(&document.as_bytes()[..end]);
    document.replace_range(start..end,insertion);
    let new_end_byte = start + insertion.len();
    Ok(InputEdit {
        start_byte: start, old_end_byte: end, new_end_byte,
        start_position, old_end_position,
        new_end_position: point(&document.as_bytes()[..new_end_byte]),
    })
}

fn apply(document: &mut String, command: &str) -> Result<InputEdit, Box<dyn Error>> {
    let fields: Vec<&str> = command.split_whitespace().collect();
    match fields.as_slice() {
        ["I", offset, code] => {
            let c = char::from_u32(u32::from_str_radix(code,16)?).ok_or("not a Unicode scalar")?;
            let at: usize = offset.parse()?;
            let mut buf = [0;4];
            Ok(replace(document,at,at,c.encode_utf8(&mut buf))?)
        }
        ["D",offset] => {
            let at: usize = offset.parse()?;
            let c = document.get(at..).and_then(|tail|tail.chars().next()).ok_or("no scalar to delete")?;
            Ok(replace(document,at,at+c.len_utf8(),"")?)
        }
        _ => Err("expected I OFFSET HEX_SCALAR or D OFFSET".into()),
    }
}

fn compare<'a, 'b>(a: Node<'a>, b: Node<'b>) -> Option<usize> {
    let mut pending = vec![(a,b)];
    let mut visited = 0;
    while let Some((a,b)) = pending.pop() {
        if a.kind() != b.kind() || a.range() != b.range() || a.is_named() != b.is_named()
            || a.is_extra() != b.is_extra() || a.is_error() != b.is_error()
            || a.has_error() != b.has_error() || a.is_missing() != b.is_missing()
            || a.child_count() != b.child_count() {
            return None;
        }
        visited += 1;
        for i in (0..a.child_count()).rev() {
            if a.field_name_for_child(i as u32) != b.field_name_for_child(i as u32) {
                return None;
            }
            pending.push((a.child(i)?,b.child(i)?));
        }
    }
    Some(visited)
}

fn configured() -> Result<Parser,tree_sitter::LanguageError> {
    let mut p = Parser::new();
    p.set_language(&tree_sitter_json::LANGUAGE.into())?;
    Ok(p)
}

fn editor<R: BufRead>(commands: R) -> Result<(),Box<dyn Error>> {
    let mut incremental = configured()?;
    let mut reference = configured()?;
    let mut doc = String::new();
    let mut old = incremental.parse(&doc,None).ok_or("initial parse cancelled")?;
    println!("step,document_bytes,new_end_byte,new_row,new_byte_column,nodes,has_error,changed_ranges");
    for (n,line) in commands.lines().enumerate() {
        let edit = apply(&mut doc,&line?)?;
        old.edit(&edit);
        let updated = incremental.parse(&doc,Some(&old)).ok_or("incremental parse cancelled")?;
        let full = reference.parse(&doc,None).ok_or("fresh parse cancelled")?;
        let nodes = compare(updated.root_node(),full.root_node()).ok_or("a node or span differs from a fresh parse")?;
        let changed = old.changed_ranges(&updated).count();
        println!("{},{},{},{},{},{},{},{}", n+1,doc.len(),edit.new_end_byte,
            edit.new_end_position.row,edit.new_end_position.column,nodes,
            u8::from(updated.root_node().has_error()),changed);
        old = updated;
    }
    Ok(())
}

fn main() -> Result<(),Box<dyn Error>> {
    editor(io::stdin().lock())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn counts_bytes_and_resets_at_newline() {
        assert_eq!(point("é\n🙂".as_bytes()), Point::new(1,4));
        assert_eq!(point("é".as_bytes()), Point::new(0,2));
    }

    #[test]
    fn edit_replaces_scalar_and_rejects_split_without_mutation() {
        let mut s = String::from("é🙂");
        assert!(replace(&mut s,1,2,"x").is_err());
        assert_eq!(s,"é🙂");
        let e = apply(&mut s,"D 2").unwrap();
        assert_eq!((e.start_byte,e.old_end_byte,e.new_end_byte),(2,6,2));
        assert_eq!(s,"é");
    }

    #[test]
    fn comparator_checks_locations_and_node_kinds() {
        let mut p = configured().unwrap();
        let a = p.parse("[1]",None).unwrap();
        let b = p.parse("[ 1]",None).unwrap();
        let c = p.parse("{ }",None).unwrap();
        assert!(compare(a.root_node(),b.root_node()).is_none());
        assert!(compare(a.root_node(),c.root_node()).is_none());
    }
}
