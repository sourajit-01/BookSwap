"use strict";

const topicAliases = new Map([
  ["cs", "computer science"], ["cse", "computer science"], ["coding", "programming"],
  ["maths", "mathematics"], ["math", "mathematics"], ["textbooks", "textbook"],
]);

function boundedText(value, max) {
  if (typeof value !== "string") return "";
  return value.trim().slice(0, max);
}

function validatePayload(payload) {
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) return null;
  const raw = typeof payload.question === "string" ? payload.question.trim() : "";
  if (!raw || raw.length > 1500 || Buffer.byteLength(raw, "utf8") > 4500) return null;
  if (payload.history != null && (!Array.isArray(payload.history) || payload.history.length > 10)) return null;
  const history = (payload.history ?? []).map(row => ({
    role: row?.role === "assistant" ? "assistant" : "user",
    text: boundedText(row?.text, 1000),
  })).filter(row => row.text);
  return { question: raw, history };
}

function budgetFrom(question) {
  const match = question.match(/(?:under|below|less than|up to|within|budget(?:\s+of)?|not over|max(?:imum)?|<=)\s*(?:₹|rs\.?|inr)?\s*(\d[\d,]*(?:\.\d{1,2})?)\s*(k)?\b/i);
  if (!match) return null;
  const value = Number(match[1].replace(/,/g, "")) * (match[2] ? 1000 : 1);
  return Number.isFinite(value) && value >= 0 && value <= 1000000 ? value : null;
}

function projectBook(id, data, starter) {
  const title = boundedText(data?.title, 120);
  const author = boundedText(data?.author, 100);
  const type = boundedText(data?.type, 25);
  const status = boundedText(data?.status, 25).toLowerCase().replace(/[_-]/g, " ");
  const visibility = boundedText(data?.visibility, 25).toLowerCase();
  if (!title || data?.deleted === true || data?.isArchived === true || data?.archived === true ||
    /^(sold|swapped|donated|removed|closed|inactive|archived|hidden|reserved|draft|sold out|pending|unavailable|deleted|private|disabled)$/.test(status) ||
    /^(private|unlisted|hidden|draft)$/.test(visibility)) return null;
  const price = typeof data?.price === "number" && Number.isFinite(data.price) &&
    data.price >= 0 && data.price <= 1000000 ? data.price : null;
  if (type.toLowerCase() === "sell" && price == null) return null;
  if (!["sell", "exchange", "swap", "donate"].includes(type.toLowerCase())) return null;
  return {
    id, title, author,
    category: boundedText(data?.category, 80),
    condition: boundedText(data?.condition, 50),
    type: type.toLowerCase() === "exchange" ? "Swap" : type,
    price: type.toLowerCase() === "sell" ? price : null,
    starter,
  };
}

const ignore = new Set("a an the for my i me you give show find recommend recommendations books book under below between within please student students good best can some want help app what is how where s in from with to and of available list listings marketplace budget affordable rupees rs inr".split(" "));
function terms(value) {
  return value.toLowerCase().match(/[a-z0-9+.#]{2,}/g)?.filter(word => !ignore.has(word) && !/^\d+$/.test(word)).flatMap(word => (topicAliases.get(word) ?? word).split(" ")) ?? [];
}

function rankCatalog(books, question, priorText = "") {
  const budget = budgetFrom(question) ?? (/(?:cheaper|budget|those|same|other|instead|more)/i.test(question) ? budgetFrom(priorText) : null);
  const modeWords = question.match(/\b(donate|donation|swap|exchange)\b/i);
  const wantsFree = /\b(free|no cost|donation)\b/i.test(question);
  const howToOnly = /\b(how (?:to|do|can|should) (?:i |we )?|explain |steps |what is |how does )/i.test(question) &&
    /\b(publish|list|description|donate|swap|sell|use|report|sign (?:in|up))\b/i.test(question) &&
    !/\b(find|recommend|show|under|below|examples?)\b/i.test(question);
  const draft = /\b(write|draft|rewrite|improve|create|suggest)\b.{0,40}\b(description|listing|selling price)\b/i.test(question);
  if (howToOnly || draft) return { books: [], budget };
  if (!/\b(find|recommend|book|books|read|reading|textbook|textbooks|cheaper|listings|affordable|available|alternatives|under|below|budget|suggest|show|those|more)\b/i.test(question)) return { books: [], budget };
  const words = [...new Set(terms(question).filter(w => !["free", "donate", "donation", "swap", "exchange", "cheap", "cheaper"].includes(w)))];
  const relevant = books.filter(b => {
    if (modeWords) {
      const requested = modeWords[1].toLowerCase();
      const target = ["donate", "donation"].includes(requested) ? "donate" : "swap";
      if (b.type.toLowerCase() !== target) return false;
    } else if (wantsFree && b.type.toLowerCase() !== "donate") return false;
    if (budget != null && !wantsFree && !modeWords) return b.type.toLowerCase() === "sell" && b.price != null && b.price <= budget;
    return true;
  }).map(b => {
    const searchable = `${b.title} ${b.author} ${b.category}`.toLowerCase();
    const score = words.reduce((n,w) => n + (searchable.includes(w) ? 1 : 0), 0);
    return { b, score };
  }).filter(x => words.length === 0 || x.score > 0)
    .sort((a,b) => b.score - a.score || Number(a.b.starter) - Number(b.b.starter) ||
      (a.b.price ?? Number.MAX_SAFE_INTEGER) - (b.b.price ?? Number.MAX_SAFE_INTEGER) ||
      a.b.title.localeCompare(b.b.title));
  return { books: relevant.slice(0, 6).map(item => item.b), budget };
}

const safeFields = [
  "title", "author", "category", "condition", "type", "price", "status", "deleted",
  "archived", "isArchived", "visibility",
];
module.exports = { validatePayload, budgetFrom, projectBook, rankCatalog, safeFields };
