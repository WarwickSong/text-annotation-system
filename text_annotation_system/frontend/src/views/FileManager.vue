<template>
  <div>
    <div class="page-header">
      <h2 class="page-title">文件管理</h2>
    </div>

    <!-- 历史上传文件 -->
    <el-card class="section-card">
      <template #header>
        <div class="card-header">
          <span>历史上传文件（{{ uploadFiles.length }}）</span>
          <el-button type="danger" size="small" :disabled="selectedUploadIds.length === 0" @click="handleClearUploads">
            清除选中 ({{ selectedUploadIds.length }})
          </el-button>
        </div>
      </template>
      <div v-if="uploadFiles.length === 0" class="empty-tip">暂无上传文件</div>
      <el-table
        v-else
        :data="uploadFiles"
        stripe
        size="small"
        @selection-change="onUploadSelectionChange"
        max-height="360"
      >
        <el-table-column type="selection" width="40" />
        <el-table-column prop="file_name" label="文件名" show-overflow-tooltip />
        <el-table-column label="大小" width="100">
          <template #default="{ row }">
            {{ formatFileSize(row.size) }}
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- 历史标注结果 -->
    <el-card class="section-card">
      <template #header>
        <div class="card-header">
          <span>历史标注结果（{{ outputFiles.length }}）</span>
          <el-button type="danger" size="small" :disabled="selectedOutputIds.length === 0" @click="handleClearOutputs">
            清除选中 ({{ selectedOutputIds.length }})
          </el-button>
        </div>
      </template>
      <div v-if="outputFiles.length === 0" class="empty-tip">暂无输出文件</div>
      <el-table
        v-else
        :data="outputFiles"
        stripe
        size="small"
        @selection-change="onOutputSelectionChange"
        max-height="360"
      >
        <el-table-column type="selection" width="40" />
        <el-table-column prop="file_name" label="文件名" show-overflow-tooltip />
        <el-table-column label="大小" width="100">
          <template #default="{ row }">
            {{ formatFileSize(row.size) }}
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- 历史任务记录 -->
    <el-card class="section-card">
      <template #header>
        <div class="card-header">
          <span>历史任务记录（{{ taskHistory.length }}）</span>
          <el-button type="danger" size="small" :disabled="selectedTaskIds.length === 0" @click="handleClearTasks">
            清除选中 ({{ selectedTaskIds.length }})
          </el-button>
        </div>
      </template>
      <div v-if="taskHistory.length === 0" class="empty-tip">暂无任务记录</div>
      <el-table
        v-else
        :data="taskHistory"
        stripe
        size="small"
        @selection-change="onTaskSelectionChange"
        max-height="360"
      >
        <el-table-column type="selection" width="40" />
        <el-table-column prop="file_name" label="文件名" show-overflow-tooltip />
        <el-table-column prop="scheme_name" label="标注方案" width="120" />
        <el-table-column label="状态" width="100">
          <template #default="{ row }">
            <el-tag v-if="row.status === 'running'" type="warning" size="small">进行中</el-tag>
            <el-tag v-else-if="row.status === 'completed'" type="success" size="small">已完成</el-tag>
            <el-tag v-else-if="row.status === 'terminated'" type="info" size="small">已终止</el-tag>
            <el-tag v-else type="info" size="small">{{ row.status }}</el-tag>
          </template>
        </el-table-column>
      </el-table>
    </el-card>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import api from '../api'

const uploadFiles = ref([])
const selectedUploadIds = ref([])

const outputFiles = ref([])
const selectedOutputIds = ref([])

const taskHistory = ref([])
const selectedTaskIds = ref([])

onMounted(() => {
  loadAll()
})

function loadAll() {
  loadUploadFiles()
  loadOutputFiles()
  loadTaskHistory()
}

async function loadUploadFiles() {
  try {
    const { data } = await api.files.history()
    uploadFiles.value = data
  } catch (e) { /* 静默 */ }
}

function onUploadSelectionChange(selection) {
  selectedUploadIds.value = selection.map(f => f.file_id)
}

async function handleClearUploads() {
  if (selectedUploadIds.value.length === 0) return
  try {
    const { data } = await api.files.clearFiles(selectedUploadIds.value)
    ElMessage.success(`已清除 ${data.deleted} 个上传文件`)
    selectedUploadIds.value = []
    await loadUploadFiles()
  } catch (e) {
    ElMessage.error('清除失败')
  }
}

async function loadOutputFiles() {
  try {
    const { data } = await api.files.outputs()
    outputFiles.value = data
  } catch (e) { /* 静默 */ }
}

function onOutputSelectionChange(selection) {
  selectedOutputIds.value = selection.map(f => f.file_id)
}

async function handleClearOutputs() {
  if (selectedOutputIds.value.length === 0) return
  try {
    await ElMessageBox.confirm(
      `确定要清除 ${selectedOutputIds.value.length} 个标注结果文件吗？`,
      '确认清除',
      { confirmButtonText: '确定', cancelButtonText: '取消', type: 'warning' }
    )
    const { data } = await api.files.clearOutputs(selectedOutputIds.value)
    ElMessage.success(`已清除 ${data.deleted} 个输出文件`)
    selectedOutputIds.value = []
    await loadOutputFiles()
  } catch (e) {
    if (e !== 'cancel') ElMessage.error('清除失败')
  }
}

async function loadTaskHistory() {
  try {
    const { data } = await api.tasks.list()
    taskHistory.value = data
  } catch (e) { /* 静默 */ }
}

function onTaskSelectionChange(selection) {
  selectedTaskIds.value = selection.map(t => t.id)
}

async function handleClearTasks() {
  if (selectedTaskIds.value.length === 0) return
  try {
    await ElMessageBox.confirm(
      `确定要清除 ${selectedTaskIds.value.length} 条任务记录吗？（进行中的任务不会被清除）`,
      '确认清除',
      { confirmButtonText: '确定', cancelButtonText: '取消', type: 'warning' }
    )
    const { data } = await api.tasks.batchDelete(selectedTaskIds.value)
    ElMessage.success(`已清除 ${data.deleted} 条任务记录`)
    selectedTaskIds.value = []
    await loadTaskHistory()
  } catch (e) {
    if (e !== 'cancel') ElMessage.error('清除失败')
  }
}

function formatFileSize(bytes) {
  if (!bytes) return '0 B'
  const sizes = ['B', 'KB', 'MB', 'GB']
  const i = Math.floor(Math.log(bytes) / Math.log(1024))
  return (bytes / Math.pow(1024, i)).toFixed(1) + ' ' + sizes[i]
}
</script>

<style scoped>
.page-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 16px;
}

.page-title {
  font-size: 20px;
  font-weight: 600;
  color: var(--app-text);
  margin: 0;
}

.section-card {
  margin-bottom: 16px;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.empty-tip {
  text-align: center;
  color: var(--app-text-secondary);
  padding: 24px 0;
  font-size: 14px;
}
</style>
