# frozen_string_literal: true

# SPDX-FileCopyrightText: Copyright (c) 2019-2026 Yegor Bugayenko
# SPDX-License-Identifier: MIT

require 'set'

class RuboCop::Cop::Elegant::NoEmptyLinesInBlocks < RuboCop::Cop::Base
  extend RuboCop::Cop::AutoCorrector

  MSG = 'Empty line inside block body is not allowed'
  public_constant :MSG

  def on_new_investigation
    super
    @reported = []
    @gaps = scan
    @heredocs = heredocs
  end

  def on_block(node)
    check(node)
  end

  def on_numblock(node)
    check(node)
  end

  def on_if(node)
    check(node)
  end

  def on_while(node)
    check(node)
  end

  def on_until(node)
    check(node)
  end

  def on_for(node)
    check(node)
  end

  def on_case(node)
    check(node)
  end

  def on_case_match(node)
    check(node)
  end

  def on_kwbegin(node)
    check(node)
  end

  private

  def check(node)
    lines = range(node)
    return if lines.nil?
    empty(lines).each { |num| register(num) }
  end

  def range(node)
    first = node.first_line + 1
    last = node.last_line - 1
    return if first > last
    (first..last)
  end

  def empty(lines)
    result = []
    lines.each do |num|
      next if @gaps.include?(num) || @heredocs.include?(num)
      result << num if processed_source.lines[num - 1].strip.empty?
    end
    result
  end

  def heredocs
    lines = Set.new
    ast = processed_source.ast
    return lines if ast.nil?
    ast.each_node do |node|
      next unless node.loc.is_a?(Parser::Source::Map::Heredoc)
      segments(node).each do |span|
        lines.merge(span.first_line..span.last_line)
      end
    end
    lines
  end

  def segments(node)
    spans = []
    if node.type == :dstr
      node.children.each do |part|
        spans << part.loc.expression if part.type == :str
      end
    else
      spans << node.loc.heredoc_body
    end
    spans
  end

  def scan
    gaps = Set.new
    ast = processed_source.ast
    return gaps if ast.nil?
    ast.each_node(:def, :defs) do |node|
      nxt = node.right_sibling
      next unless nxt.is_a?(RuboCop::AST::Node)
      next unless %i[def defs].include?(nxt.type)
      first = node.last_line + 1
      last = nxt.first_line - 1
      next if first > last
      gaps.merge(first..last)
    end
    gaps
  end

  def register(num)
    return if @reported.include?(num)
    @reported << num
    target = processed_source.buffer.line_range(num)
    add_offense(target) do |corrector|
      corrector.remove(fullrange(target))
    end
  end

  def fullrange(target)
    ending = target.end_pos
    ending += 1 if processed_source.buffer.source[ending] == "\n"
    target.with(end_pos: ending)
  end
end
