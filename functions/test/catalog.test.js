"use strict";
const assert = require("node:assert/strict");
const { test } = require("node:test");
const { validatePayload, budgetFrom, projectBook, rankCatalog } = require("../catalog");
const sale = (id, category, price, starter = false) => projectBook(id, {
  title: id, author: "Author", category, price, type: "Sell",
}, starter);

test("quotes in INR and interprets budgets and grouped thousands", () => {
  assert.equal(budgetFrom("Find books under ₹500"), 500);
  assert.equal(budgetFrom("budget of INR 1,299"), 1299);
  assert.equal(budgetFrom("up to Rs. 1.5k"), 1500);
  assert.equal(budgetFrom("I read 50 books"), null);
});
test("only projects fields permitted for AI and filters unavailable listings", () => {
  const entry = projectBook("known", {
    title: "Book", category: "CS", type: "Donate", price: 1,
    sellerId: "uid", location: "address", description: "private",
  }, true);
  assert.deepEqual(entry, {
    id: "known", title: "Book", author: "", category: "CS",
    condition: "", type: "Donate", price: null, starter: true,
  });
  assert.equal(projectBook("gone", {title:"Old",type:"Sell",status:"sold",price:100}), null);
  assert.equal(projectBook("private", {title:"Old",type:"Sell",visibility:"private",price:100}), null);
});
test("recommendations respect category, budget, and starter labeling", () => {
  const samples = [sale("Mathematics","Mathematics",150), sale("Mechanics","Engineering",300),
    sale("Statics","Engineering",499,true), sale("Dynamics","Engineering",700)];
  const result = rankCatalog(samples, "Find engineering books under ₹500");
  assert.deepEqual(result.books.map(book=>[book.id,book.starter]), [["Mechanics",false],["Statics",true]]);
  assert.equal(result.budget,500);
  assert.deepEqual(rankCatalog(samples, "How can I donate old textbooks?").books, []);
});
test("payload only accepts bounded inputs and history", () => {
  assert.equal(validatePayload({question:" ",history:[]}),null);
  assert.equal(validatePayload({question:"x".repeat(1501)}),null);
  assert.equal(validatePayload({question:"Valid",history:Array(11).fill({})}),null);
  const value = validatePayload({question:"  Valid ",history:[null,{role:"system",text:"  context "}]});
  assert.deepEqual(value,{question:"Valid",history:[{role:"user",text:"context"}]});
});
