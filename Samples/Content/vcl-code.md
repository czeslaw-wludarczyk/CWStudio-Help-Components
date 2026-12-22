# Code highlighting

Fenced code blocks that declare a language are coloured by the built-in highlighter.

## Pascal

```pascal
procedure TMainForm.ButtonOkClick(Sender: TObject);
var
  LCount: Integer;
begin
  { count the items }
  LCount := ListBox1.Items.Count;
  if LCount > 0 then
    ShowMessage('Items: ' + IntToStr(LCount)) // done
  else
    Close;
end;
```

## SQL

```sql
SELECT c.name, COUNT(o.id) AS orders
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.id
WHERE c.active = 1 -- only active customers
GROUP BY c.name
ORDER BY orders DESC;
```

## JSON

```json
{
  "title": "Demo",
  "contexts": [100, 200],
  "enabled": true,
  "parent": null
}
```

## XML

```xml
<?xml version="1.0"?>
<topic id="demo" lang="en">
  <!-- a comment -->
  <title>Code highlighting</title>
</topic>
```

## Images

Images are loaded through the project's content source (folder, zip or resource):

![Logo](img/logo.png) and an inline icon ![icon](img/icon.png){width=16 height=16} in text.

![Main window](img/main-window.png "The main window"){width=320}
