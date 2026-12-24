# The field a book's title is typed in. Up to 20 characters.
title-field = Title

# Button that adds the typed book. Up to 12 characters.
add = Add

# How many books are in the list, under the field.
# @arg count: number
book-count = { $count ->
    [one] { $count } book
   *[other] { $count } books
}

# The book added last. $title is what the user typed.
last-added = Added “{ $title }”

# Button that shows the window in Arabic: the language's own name, in that language.
in-arabic = العربية

# Button that shows the window in English: the language's own name, in that language.
in-english = English
