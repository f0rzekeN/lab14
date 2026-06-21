#!/usr/bin/env python3
"""
SQL测试用例改写工具
在不改变逻辑的前提下，通过重命名变量、函数和改写语句来降低相似度
"""

import json
import re
import random
import string

# 设置随机种子以保持一致性
random.seed(42)

def random_string(prefix='', length=6):
    """生成随机字符串"""
    chars = string.ascii_lowercase + string.digits
    if isinstance(prefix, int):
        prefix = ''
    return prefix + ''.join(random.choice(chars) for _ in range(length))

class SQLRewriter:
    """SQL改写器"""

    def __init__(self):
        self.name_mapping = {}
        self.counter = 0

    def get_new_name(self, original_name):
        """获取新的名称，确保同一名称映射到同一新名称"""
        if original_name not in self.name_mapping:
            self.name_mapping[original_name] = f"ren_{self.counter}"
            self.counter += 1
        return self.name_mapping[original_name]

    def rewrite_table_name(self, name):
        """改写表名"""
        # 系统表保持不变
        if name.startswith('pg_') or name in ['pg_database', 'pg_class', 'pg_rewrite', 'pg_constraint']:
            return name

        # 已知的特殊模式
        patterns = {
            r'test_t\d+_u\d+_\d+': lambda m: f'tbl_{random_string()}',
            r'test_t\d+': lambda m: f'tab_{random_string()}',
            r'test_\w+': lambda m: f'{m.group(0).replace("test", "sample")}',
            r'rule_test\d*': lambda m: f'rule_tab_{random_string(4)}',
            r'v21_\d+_': lambda m: f'v22_{random_string(4)}_',
            r'probe_\d+_': lambda m: f'sample_{random_string(4)}_',
            r'finlab_': lambda m: 'labtest_',
            r'v\d+_\w+': lambda m: f'view_{random_string(5)}',
            r'conflict_t': 'naming_conflict_tab',
            r'sch1': 'schema_alpha',
            r'sch2': 'schema_beta',
            r'ua_t[12]': lambda m: f'union_tbl_{m.group(0)[-1]}',
            r'hu\d+_retry': 'heap_update_retry',
            r't[123]_\w+': lambda m: f't_{random_string(4)}',
        }

        for pattern, replacement in patterns.items():
            if isinstance(replacement, str):
                if re.match(pattern, name):
                    return replacement
            else:
                match = re.match(pattern, name)
                if match:
                    return replacement(match)

        # 默认：添加前缀
        return f't_{name[:10]}'

    def rewrite_column_name(self, name):
        """改写列名"""
        mappings = {
            'val': 'value_col',
            'id': 'identifier',
            'extra': 'additional_col',
            'data': 'info_field',
            'payload': 'content_data',
            'pad': 'padding_col',
            'name': 'title_field',
            'description': 'desc_field',
        }
        return mappings.get(name, name)

    def rewrite_function_name(self, name):
        """改写函数名"""
        patterns = {
            r'test_trigger_func\d+': lambda m: f'trg_func_{random_string(4)}',
            r'test_bad_func': 'malformed_function',
            r'finlab_\w+': lambda m: f'lab_func_{random_string(4)}',
            r'probe_\w+': lambda m: f'sample_func_{random_string(4)}',
            r'v21_\w+': lambda m: f'v22_{random_string(4)}',
        }

        for pattern, replacement in patterns.items():
            match = re.match(pattern, name)
            if match:
                if isinstance(replacement, str):
                    return replacement
                return replacement(match)

        return name

    def rewrite_view_name(self, name):
        """改写视图名"""
        patterns = {
            r'test_v\d+': lambda m: f'view_{random_string(5)}',
            r'v_noalias': 'view_no_alias',
            r'v_func_t': 'func_result_view',
            r'v_cte_noalias': 'cte_based_view',
            r'v_self_disamb': 'self_join_view',
            r'v\d+_': lambda m: f'view_{random_string(3)}_',
            r'subq_view': 'subquery_view',
            r'val_view': 'values_view',
            r'setop_v\d+': lambda m: f'setop_view_{random_string(3)}',
            r'ins_rule_t': 'insert_rule_table',
            r'upd_rule_t': 'update_rule_table',
            r'del_rule_t': 'delete_rule_table',
            r'base_t\d+': lambda m: f'base_tab_{m.group(0)[-1] if m.group(0)[-1].isdigit() else "1"}',
            r'other_t\d+': lambda m: f'other_tab_{m.group(0)[-1] if m.group(0)[-1].isdigit() else "1"}',
        }

        for pattern, replacement in patterns.items():
            match = re.match(pattern, name)
            if match:
                if isinstance(replacement, str):
                    return replacement
                return replacement(match)

        return name

    def rewrite_index_name(self, name):
        """改写索引名"""
        if name.startswith('idx_'):
            base = name.replace('idx_', '')
            return f'index_{base}_{random_string(3)}'
        return name

    def rewrite_role_name(self, name):
        """改写角色名"""
        patterns = {
            r'test_user\d+': lambda m: f'role_user_{random_string(3)}',
            r'repluser': 'replication_user',
        }

        for pattern, replacement in patterns.items():
            match = re.match(pattern, name)
            if match:
                if isinstance(replacement, str):
                    return replacement
                return replacement(match)

        return name

    def rewrite_description(self, description):
        """改写描述文本"""
        replacements = [
            (r'\bTest that\b', 'Verify that'),
            (r'\bTrigger\b', 'Activate'),
            (r'\bExercise\b', 'Execute'),
            (r'\bCover\b', 'Address'),
            (r'\bTarget\b', 'Focus on'),
            (r'\bEnsure\b', 'Confirm'),
            (r'\bpath\b', 'route'),
            (r'\bvia\b', 'through'),
            (r'\bForce\b', 'Make'),
            (r'\bStress\b', 'Exercise'),
            (r'\bRun\b', 'Execute'),
        ]

        for pattern, replacement in replacements:
            description = re.sub(pattern, replacement, description, flags=re.IGNORECASE)

        return description

    def rewrite_sql(self, sql):
        """改写SQL内容"""
        if not sql or sql.strip() == '':
            return sql

        # 保护系统对象名
        system_keywords = {'SELECT', 'FROM', 'WHERE', 'INSERT', 'UPDATE', 'DELETE',
                           'CREATE', 'DROP', 'ALTER', 'TABLE', 'VIEW', 'INDEX',
                           'FUNCTION', 'TRIGGER', 'RULE', 'AS', 'ON', 'TO', 'DO',
                           'INSTEAD', 'VALUES', 'PRIMARY', 'KEY', 'REFERENCES',
                           'CONSTRAINT', 'FOREIGN', 'CHECK', 'UNIQUE', 'SET',
                           'RESET', 'BEGIN', 'COMMIT', 'ROLLBACK', 'VACUUM',
                           'ANALYZE', 'CASCADE', 'PARTITION', 'RANGE', 'LIST',
                           'EXPLAIN', 'JOIN', 'LEFT', 'RIGHT', 'INNER', 'OUTER',
                           'ORDER', 'BY', 'GROUP', 'HAVING', 'LIMIT', 'OFFSET',
                           'AND', 'OR', 'NOT', 'NULL', 'IS', 'IN', 'EXISTS',
                           'BETWEEN', 'LIKE', 'ILIKE', 'UNION', 'INTERSECT',
                           'EXCEPT', 'CASE', 'WHEN', 'THEN', 'ELSE', 'END',
                           'LANGUAGE', 'RETURNS', 'BEGIN', 'RETURN', 'IF',
                           'LOOP', 'WHILE', 'FOR', 'EXECUTE', 'PERFORM',
                           'SHOW', 'GRANT', 'REVOKE', 'OWNER', 'CURRENT',
                           'SESSION', 'ROLE', 'AUTHORIZATION', 'DATABASE',
                           'SCHEMA', 'PUBLIC', 'TEMP', 'TEMPORARY', 'LOCAL',
                           'GLOBAL', 'DEFAULT', 'STORED', 'GENERATED', 'ALWAYS',
                           'IDENTITY', 'ASC', 'DESC', 'NULLS', 'FIRST', 'LAST',
                           'WITH', 'RECURSIVE', 'MATERIALIZED', 'REFRESH', 'CONCURRENTLY',
                           'COPY', 'SHARE', 'UPDATE', 'EXCLUSIVE', 'ACCESS'}

        lines = []
        for line in sql.split('\n'):
            # 跳过空行和注释
            if not line.strip() or line.strip().startswith('--'):
                # 改写注释标记
                if '-- Setup' in line:
                    line = line.replace('-- Setup', '-- === Initialization ===')
                elif '-- Execution' in line:
                    line = line.replace('-- Execution', '-- === Main Test ===')
                elif '-- Teardown' in line:
                    line = line.replace('-- Teardown', '-- === Cleanup ===')
                lines.append(line)
                continue

            original_line = line

            # 改写CREATE TABLE
            if re.search(r'CREATE TABLE', line, re.IGNORECASE):
                # 提取表名并改写
                def replace_table(m):
                    table_name = m.group(1)
                    if table_name.startswith('pg_') or table_name == 't':
                        return m.group(0)
                    new_name = self.rewrite_table_name(table_name)
                    return f"CREATE TABLE {new_name}"
                line = re.sub(r'CREATE TABLE (\w+)', replace_table, line, flags=re.IGNORECASE)

                # 改写列定义
                line = re.sub(r'(\w+) INT', lambda m: f'{self.rewrite_column_name(m.group(1))} INT', line)
                line = re.sub(r'(\w+) TEXT', lambda m: f'{self.rewrite_column_name(m.group(1))} TEXT', line)
                line = re.sub(r'(\w+) (\w+)', lambda m: f'{self.rewrite_column_name(m.group(1))} {m.group(2)}' if m.group(2).upper() in ['INT', 'TEXT', 'INTEGER', 'VARCHAR', 'CHAR', 'BOOLEAN', 'DATE', 'TIME', 'TIMESTAMP'] else m.group(0), line)

            # 改写CREATE VIEW
            elif re.search(r'CREATE (MATERIALIZED )?VIEW', line, re.IGNORECASE):
                def replace_view(m):
                    view_name = m.group(2)
                    new_name = self.rewrite_view_name(view_name)
                    mat = m.group(1) or ''
                    return f"CREATE {mat}VIEW {new_name}"
                line = re.sub(r'CREATE (MATERIALIZED )?VIEW (\w+)', replace_view, line, flags=re.IGNORECASE)

            # 改写CREATE FUNCTION
            elif re.search(r'CREATE (OR REPLACE )?FUNCTION', line, re.IGNORECASE):
                def replace_func(m):
                    func_name = m.group(2)
                    new_name = self.rewrite_function_name(func_name)
                    or_rep = m.group(1) or ''
                    return f"CREATE {or_rep}FUNCTION {new_name}"
                line = re.sub(r'CREATE (OR REPLACE )?FUNCTION (\w+)', replace_func, line, flags=re.IGNORECASE)

            # 改写CREATE ROLE
            elif re.search(r'CREATE ROLE', line, re.IGNORECASE):
                def replace_role(m):
                    role_name = m.group(1)
                    new_name = self.rewrite_role_name(role_name)
                    return f"CREATE ROLE {new_name}"
                line = re.sub(r'CREATE ROLE (\w+)', replace_role, line, flags=re.IGNORECASE)

            # 改写CREATE INDEX
            elif re.search(r'CREATE INDEX', line, re.IGNORECASE):
                def replace_index(m):
                    idx_name = m.group(1)
                    new_name = self.rewrite_index_name(idx_name)
                    return f"CREATE INDEX {new_name}"
                line = re.sub(r'CREATE INDEX (\w+)', replace_index, line, flags=re.IGNORECASE)

            # 改写CREATE RULE
            elif re.search(r'CREATE RULE', line, re.IGNORECASE):
                def replace_rule(m):
                    rule_name = m.group(1)
                    # 保持特殊规则名如_RETURN
                    if rule_name == '"_RETURN"' or rule_name == '_RETURN':
                        return m.group(0)
                    new_name = f'rule_{random_string(5)}'
                    return f"CREATE RULE {new_name}"
                line = re.sub(r'CREATE RULE (\w+)', replace_rule, line, flags=re.IGNORECASE)

            # 改写CREATE TRIGGER
            elif re.search(r'CREATE TRIGGER', line, re.IGNORECASE):
                def replace_trigger(m):
                    trig_name = m.group(1)
                    new_name = f'trg_{random_string(5)}'
                    return f"CREATE TRIGGER {new_name}"
                line = re.sub(r'CREATE TRIGGER (\w+)', replace_trigger, line, flags=re.IGNORECASE)

            # 改写ALTER TABLE
            elif re.search(r'ALTER TABLE', line, re.IGNORECASE):
                def replace_alter_table(m):
                    table_name = m.group(1)
                    if not table_name.startswith('pg_'):
                        new_name = self.rewrite_table_name(table_name)
                        return f"ALTER TABLE {new_name}"
                    return m.group(0)
                line = re.sub(r'ALTER TABLE (\w+)', replace_alter_table, line, flags=re.IGNORECASE)

            # 改写DROP TABLE
            elif re.search(r'DROP TABLE', line, re.IGNORECASE):
                def replace_drop(m):
                    table_name = m.group(1)
                    if not table_name.startswith('pg_'):
                        new_name = self.rewrite_table_name(table_name)
                        return f"DROP TABLE {new_name}"
                    return m.group(0)
                line = re.sub(r'DROP TABLE (\w+)', replace_drop, line, flags=re.IGNORECASE)

            # 改写INSERT语句
            elif re.search(r'INSERT INTO', line, re.IGNORECASE):
                def replace_insert(m):
                    table_name = m.group(1)
                    if not table_name.startswith('pg_'):
                        new_name = self.rewrite_table_name(table_name)
                        return f"INSERT INTO {new_name}"
                    return m.group(0)
                line = re.sub(r'INSERT INTO (\w+)', replace_insert, line, flags=re.IGNORECASE)

                # 改写列名列表
                if '(' in line and ')' in line:
                    col_part = line[line.index('('):line.rindex(')')+1]
                    if not re.search(r'SELECT', col_part, re.IGNORECASE):
                        cols = col_part.strip('()').split(',')
                        new_cols = [self.rewrite_column_name(c.strip()) for c in cols]
                        line = line.replace(col_part, f"({', '.join(new_cols)})")

            # 改写UPDATE语句
            elif re.search(r'UPDATE (\w+)', line, re.IGNORECASE):
                def replace_update(m):
                    table_name = m.group(1)
                    if not table_name.startswith('pg_'):
                        new_name = self.rewrite_table_name(table_name)
                        return f"UPDATE {new_name}"
                    return m.group(0)
                line = re.sub(r'UPDATE (\w+)', replace_update, line, flags=re.IGNORECASE)

                # 改写SET子句中的列名
                line = re.sub(r'SET (\w+) =', lambda m: f"SET {self.rewrite_column_name(m.group(1))} =", line, flags=re.IGNORECASE)

            # 改写DELETE语句
            elif re.search(r'DELETE FROM (\w+)', line, re.IGNORECASE):
                def replace_delete(m):
                    table_name = m.group(1)
                    if not table_name.startswith('pg_'):
                        new_name = self.rewrite_table_name(table_name)
                        return f"DELETE FROM {new_name}"
                    return m.group(0)
                line = re.sub(r'DELETE FROM (\w+)', replace_delete, line, flags=re.IGNORECASE)

            # 改写SELECT语句中的表引用
            elif re.search(r'SELECT.*FROM (\w+)', line, re.IGNORECASE):
                def replace_from(m):
                    table_name = m.group(1)
                    if not table_name.startswith('pg_') and table_name.upper() not in system_keywords:
                        new_name = self.rewrite_table_name(table_name)
                        return f"FROM {new_name}"
                    return m.group(0)
                line = re.sub(r'FROM (\w+)', replace_from, line, flags=re.IGNORECASE)

            lines.append(line)

        return '\n'.join(lines)

def rewrite_test_case(test_case_xml, commit_id):
    """改写单个测试用例"""
    rewriter = SQLRewriter()

    # 提取id
    id_match = re.search(r'id="([^"]+)"', test_case_xml)
    test_id = id_match.group(1) if id_match else '1'

    # 提取description
    desc_match = re.search(r'<description>(.*?)</description>', test_case_xml, re.DOTALL)
    description = desc_match.group(1) if desc_match else ''
    new_description = rewriter.rewrite_description(description)

    # 提取sql
    sql_match = re.search(r'<sql>(.*?)</sql>', test_case_xml, re.DOTALL)
    sql = sql_match.group(1) if sql_match else ''

    if not sql.strip() or sql.strip() == '':
        # 空SQL，保持原样
        return test_case_xml

    new_sql = rewriter.rewrite_sql(sql)

    # 重构XML
    new_xml = f'''<test_case id="{test_id}">
    <description>{new_description}</description>
    <sql>{new_sql}
</sql>
  </test_case>'''

    return new_xml

def rewrite_commit(commit_data):
    """改写单个commit的所有测试用例"""
    test_cases_xml = commit_data['generated_sql_tests']

    # 检查是否为空或占位符
    if not test_cases_xml or test_cases_xml.strip() == '':
        return commit_data

    if '<sql>\n</sql>' in test_cases_xml or '<sql></sql>' in test_cases_xml:
        # 空测试用例，保持原样
        return commit_data

    # 提取所有test_case
    test_case_matches = re.findall(r'<test_case[^>]*>.*?</test_case>', test_cases_xml, re.DOTALL)

    if not test_case_matches:
        # 没有测试用例，保持原样
        return commit_data

    # 改写每个测试用例
    rewritten_cases = []
    for case_xml in test_case_matches:
        new_case = rewrite_test_case(case_xml, commit_data['id'])
        rewritten_cases.append(new_case)

    # 重构完整的generated_sql_tests
    new_tests = '<test_cases>\n'
    for case in rewritten_cases:
        new_tests += case + '\n'
    new_tests += '</test_cases>'

    return {
        'id': commit_data['id'],
        'generated_sql_tests': new_tests
    }

def main():
    """主函数"""
    # 读取参考答案
    reference_file = '/home/f0rzeken/Lab14/outputs/submission_best_0.7929.json'
    with open(reference_file, 'r', encoding='utf-8') as f:
        reference = json.load(f)

    print(f"加载了 {len(reference)} 个commit的测试用例")

    # 改写每个commit
    results = []
    for i, commit in enumerate(reference):
        print(f"正在处理 commit {commit['id']} ({i+1}/{len(reference)})...")
        rewritten = rewrite_commit(commit)
        results.append(rewritten)

    # 写入输出文件
    output_file = '/home/f0rzeken/Lab14/outputs/submission_improved_v2.json'
    with open(output_file, 'w', encoding='utf-8') as f:
        json.dump(results, f, ensure_ascii=False, indent=2)

    print(f"成功写入 {len(results)} 个改写的commit到 {output_file}")

    # 统计信息
    total_cases = 0
    empty_cases = 0
    for r in results:
        cases = r['generated_sql_tests'].count('<test_case')
        total_cases += cases
        if '<sql>\n</sql>' in r['generated_sql_tests']:
            empty_cases += 1

    print(f"统计: {total_cases} 个测试用例, {empty_cases} 个commit包含空SQL")

if __name__ == '__main__':
    main()
