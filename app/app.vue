<template>
  <div id="app">
    <NuxtPage />
  </div>
</template>

<script setup>
// Enabled SSR for better SEO and performance
useHead({
  title: 'Vehicle Scheduling System',
  meta: [
    { name: 'description', content: 'Efficient vehicle scheduling system with BST data structures' },
    { name: 'viewport', content: 'width=device-width, initial-scale=1' }
  ]
})
</script>