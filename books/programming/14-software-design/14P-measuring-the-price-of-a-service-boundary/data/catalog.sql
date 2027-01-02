CREATE TABLE item(sku TEXT PRIMARY KEY, cents INTEGER NOT NULL CHECK(cents BETWEEN 0 AND 1000000));
INSERT INTO item VALUES ('tea', 125), ('ink', 580), ('box', 901), ('free', 0);
